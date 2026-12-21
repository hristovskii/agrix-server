import Foundation
import Hummingbird

/// Forwards an upload to Pl@ntNet with the server's own API key.
struct PlantNetClient: Sendable {
    let apiKey: String
    /// Returns the response body and HTTP status. Tests replace it with a fake Pl@ntNet.
    var send: @Sendable (URLRequest) async throws -> (Data, Int) = { request in
        let (data, response) = try await URLSession.shared.data(for: request)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    func identify(path: String, query: String?, contentType: String, body: Data) async throws -> Data {
        var components = URLComponents(string: "https://my-api.plantnet.org/v2/\(path)")!
        components.percentEncodedQuery = query
        // Drop any key the caller sent; only the server's key is ever used.
        let options = (components.queryItems ?? []).filter { $0.name != "api-key" }
        components.queryItems = options + [URLQueryItem(name: "api-key", value: apiKey)]

        var request = URLRequest(url: components.url!)
        request.httpMethod = "POST"
        request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        request.timeoutInterval = 25  // below the app's 30 s, so the app gets our error, not its own timeout

        let data: Data
        let status: Int
        do {
            (data, status) = try await send(request)
        } catch {
            // Not logged: a URLError contains the full URL, and with it the key.
            throw HTTPError(.badGateway, message: "Pl@ntNet could not be reached.")
        }
        switch status {
        case 200..<300: return data
        case 400..<500: throw HTTPError(.init(code: status), message: "Pl@ntNet rejected the request (\(status)).")
        default: throw HTTPError(.badGateway, message: "Pl@ntNet is having trouble (\(status)).")
        }
    }
}
