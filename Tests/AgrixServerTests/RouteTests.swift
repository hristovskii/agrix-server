import Foundation
import Hummingbird
import HummingbirdTesting
import Testing
@testable import AgrixServer

struct RouteTests {
    private static let multipart: HTTPFields = [.contentType: "multipart/form-data; boundary=X"]
    private static let upload = ByteBuffer(string: "--X\r\n\r\nphoto\r\n--X--\r\n")

    /// Sends one request and returns the status and body.
    private func call(
        _ plantNet: PlantNetClient?, _ uri: String, method: HTTPRequest.Method = .post,
        headers: HTTPFields = multipart, body: ByteBuffer? = upload
    ) async throws -> (status: Int, body: String) {
        try await Application(router: makeRouter(plantNet: plantNet)).test(.router) { client in
            try await client.execute(uri: uri, method: method, headers: headers, body: body) {
                ($0.status.code, String(buffer: $0.body))
            }
        }
    }

    private func upstream(status: Int, body: String = "{}") -> PlantNetClient {
        PlantNetClient(apiKey: "SERVER-KEY") { _ in (Data(body.utf8), status) }
    }

    @Test func healthReportsTheMode() async throws {
        let demo = try await call(nil, "/health", method: .get, headers: [:], body: nil)
        #expect(demo.status == 200)
        #expect(demo.body.contains(#""mode":"demo""#))
        let live = try await call(upstream(status: 200), "/health", method: .get, headers: [:], body: nil)
        #expect(live.body.contains(#""mode":"live""#))
        #expect(!live.body.contains("SERVER-KEY"))
    }

    @Test(arguments: [("/v2/identify/all", "scientificName"), ("/v2/diseases/identify", "PHYTIN")])
    func demoModeReturnsSamples(uri: String, expected: String) async throws {
        let response = try await call(nil, uri)
        #expect(response.status == 200)
        #expect(response.body.contains(expected))
    }

    @Test func badUploadsAreRejected() async throws {
        let uri = "/v2/identify/all"
        #expect(try await call(nil, uri, headers: [.contentType: "application/json"]).status == 400)
        #expect(try await call(nil, uri, headers: [:]).status == 400)
        #expect(try await call(nil, uri, body: nil).status == 400)
        let tooBig = ByteBuffer(repeating: 0, count: maximumUploadBytes + 1)
        #expect(try await call(nil, uri, body: tooBig).status == 413)
    }

    @Test func forwardsTheUploadWithTheServersKeyOnly() async throws {
        let client = PlantNetClient(apiKey: "SERVER-KEY") { request in
            let items = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            #expect(request.url?.host() == "my-api.plantnet.org")
            #expect(request.url?.path() == "/v2/diseases/identify")
            #expect(items.filter { $0.name == "api-key" }.map(\.value) == ["SERVER-KEY"])
            #expect(items.contains(URLQueryItem(name: "lang", value: "en")))
            #expect(request.value(forHTTPHeaderField: "Content-Type") == "multipart/form-data; boundary=X")
            #expect(request.httpBody == Data(buffer: Self.upload))
            return (Data(#"{"results":[]}"#.utf8), 200)
        }
        let response = try await call(client, "/v2/diseases/identify?api-key=CALLER&lang=en")
        #expect(response.status == 200)
        #expect(response.body == #"{"results":[]}"#)
    }

    @Test(arguments: [(400, 400), (401, 401), (404, 404), (429, 429), (500, 502), (0, 502)])
    func upstreamErrorsAreMapped(upstreamStatus: Int, expected: Int) async throws {
        #expect(try await call(upstream(status: upstreamStatus), "/v2/identify/all").status == expected)
    }

    @Test func unreachableUpstreamIsBadGatewayAndHidesTheKey() async throws {
        let client = PlantNetClient(apiKey: "SERVER-KEY") { _ in throw URLError(.cannotConnectToHost) }
        let response = try await call(client, "/v2/identify/all")
        #expect(response.status == 502)
        #expect(!response.body.contains("SERVER-KEY"))
    }
}
