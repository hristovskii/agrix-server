import Foundation
import Hummingbird

struct Health: ResponseEncodable {
    let status: String
    let mode: String
}

let maximumUploadBytes = 10 * 1024 * 1024

/// - Parameter plantNet: nil means demo mode: the bundled sample responses are returned.
func makeRouter(plantNet: PlantNetClient?) -> Router<BasicRequestContext> {
    let router = Router()

    router.get("health") { _, _ in
        Health(status: "ok", mode: plantNet == nil ? "demo" : "live")
    }

    // Same paths and JSON as Pl@ntNet, so a client only has to change its base URL.
    for (path, sample) in [("identify/all", "plantnet_identify"), ("diseases/identify", "plantnet_diseases")] {
        router.post(RouterPath("v2/\(path)")) { request, _ -> Response in
            guard let contentType = request.headers[.contentType],
                  contentType.lowercased().hasPrefix("multipart/form-data") else {
                throw HTTPError(.badRequest, message: "Send the photo as multipart/form-data.")
            }
            let upload = Data(try await request.body.collect(upTo: maximumUploadBytes).readableBytesView)
            guard !upload.isEmpty else {
                throw HTTPError(.badRequest, message: "The upload is empty.")
            }

            let json: Data
            if let plantNet {
                json = try await plantNet.identify(
                    path: path, query: request.uri.query, contentType: contentType, body: upload
                )
            } else {
                json = try sampleResponse(named: sample)
            }
            return Response(
                status: .ok,
                headers: [.contentType: "application/json; charset=utf-8"],
                body: .init(byteBuffer: ByteBuffer(bytes: json))
            )
        }
    }
    return router
}

private func sampleResponse(named name: String) throws -> Data {
    guard let url = Bundle.module.url(forResource: name, withExtension: "json") else {
        throw HTTPError(.internalServerError, message: "Sample data is missing.")
    }
    return try Data(contentsOf: url)
}
