import Foundation

struct HealthStatus: Codable, Equatable {
    var ok: Bool
    var port: Int?
    var server: String?
    var source: String?
}

struct MawSession: Codable, Identifiable, Equatable {
    var id: String { name }
    var name: String
    var windows: [MawWindow]
}

struct MawWindow: Codable, Identifiable, Equatable {
    var id: String { "\(index)-\(name)" }
    var index: Int
    var name: String
    var active: Bool?
    var panes: [MawPane]?
}

struct MawPane: Codable, Identifiable, Equatable {
    var id: String { target ?? title ?? "pane" }
    var target: String?
    var title: String?
}

struct TeamsStatus: Equatable { var count: Int }

struct TrayConfig: Codable {
    var serveURL: String?
    var dashboardURL: String?
}

final class MawServeClient: @unchecked Sendable {
    let baseURL: URL
    let dashboardURL: URL
    private let session: URLSession

    init(baseURL: URL = MawServeClient.configuredBaseURL(), session: URLSession = .shared) {
        self.baseURL = baseURL
        self.dashboardURL = MawServeClient.configuredDashboardURL(baseURL: baseURL)
        self.session = session
    }

    func health() async throws -> HealthStatus {
        try await get("/api/health", as: HealthStatus.self)
    }

    func sessions() async throws -> [MawSession] {
        let data = try await data("/api/sessions")
        if let direct = try? JSONDecoder().decode([MawSession].self, from: data) { return direct }
        return try JSONDecoder().decode(SessionEnvelope.self, from: data).sessions
    }

    func teams() async throws -> TeamsStatus {
        let data = try await data("/api/teams")
        if let envelope = try? JSONDecoder().decode(TeamsEnvelope.self, from: data) { return TeamsStatus(count: envelope.count) }
        if let array = try? JSONDecoder().decode([TeamItem].self, from: data) { return TeamsStatus(count: array.count) }
        return TeamsStatus(count: 0)
    }

    private func get<T: Decodable>(_ path: String, as type: T.Type) async throws -> T {
        try JSONDecoder().decode(T.self, from: try await data(path))
    }

    private func data(_ path: String) async throws -> Data {
        let url = baseURL.appending(path: path.trimmingCharacters(in: CharacterSet(charactersIn: "/")))
        let (data, response) = try await session.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode ?? 500 < 400 else { throw URLError(.badServerResponse) }
        return data
    }

    static func configuredBaseURL() -> URL {
        if let value = ProcessInfo.processInfo.environment["MAW_SERVE_URL"], let url = URL(string: value) { return url }
        if let config = loadConfig(), let value = config.serveURL, let url = URL(string: value) { return url }
        return URL(string: "http://localhost:3456")!
    }

    static func configuredDashboardURL(baseURL: URL) -> URL {
        if let config = loadConfig(), let value = config.dashboardURL, let url = URL(string: value) { return url }
        return baseURL
    }

    private static func loadConfig() -> TrayConfig? {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let url = home.appending(path: ".config/maw-tray/config.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(TrayConfig.self, from: data)
    }
}

private struct SessionEnvelope: Decodable { var sessions: [MawSession] }
private struct TeamItem: Decodable {}
private struct TeamsEnvelope: Decodable {
    var count: Int
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        count = try c.decodeIfPresent(Int.self, forKey: .count)
            ?? c.decodeIfPresent(Int.self, forKey: .teams)
            ?? c.decodeIfPresent([TeamItem].self, forKey: .teams)?.count
            ?? 0
    }
    enum CodingKeys: String, CodingKey { case count, teams }
}
