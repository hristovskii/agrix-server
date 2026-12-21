import Foundation
import Hummingbird

@main
struct AgrixServer {
    static func main() async throws {
        let rawKey = ProcessInfo.processInfo.environment["PLANTNET_API_KEY"] ?? ""
        let key = rawKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let plantNet = key.isEmpty ? nil : PlantNetClient(apiKey: key)

        // 127.0.0.1 only: there is no login, so other machines must not be able to use the key.
        let app = Application(
            router: makeRouter(plantNet: plantNet),
            configuration: .init(address: .hostname("127.0.0.1", port: 8080), serverName: "AgrixServer")
        )
        print("Agrix server on http://localhost:8080 (\(plantNet == nil ? "demo" : "live") mode). Press Ctrl+C to stop.")
        try await app.runService()
    }
}
