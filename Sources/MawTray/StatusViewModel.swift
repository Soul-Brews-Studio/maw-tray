import Foundation

@MainActor
final class StatusViewModel: ObservableObject {
    @Published private(set) var health = HealthStatus(ok: false, port: nil, server: nil, source: nil)
    @Published private(set) var sessions: [MawSession] = []
    @Published private(set) var teams = TeamsStatus(count: 0)
    @Published private(set) var lastError: String?

    let client: MawServeClient

    init(client: MawServeClient = MawServeClient()) {
        self.client = client
    }

    var isHealthy: Bool { health.ok && lastError == nil }
    var portLabel: String { health.port.map { ":\($0)" } ?? client.baseURL.port.map { ":\($0)" } ?? client.baseURL.absoluteString }
    var sessionCount: Int { sessions.count }

    func start() {
        Task { await pollHealthLoop() }
        Task { await pollSessionsLoop() }
        Task { await pollTeamsLoop() }
    }

    func refreshNow() {
        Task {
            await refreshHealth()
            await refreshSessions()
            await refreshTeams()
        }
    }

    private func pollHealthLoop() async {
        while !Task.isCancelled {
            await refreshHealth()
            try? await Task.sleep(for: .seconds(5))
        }
    }

    private func pollSessionsLoop() async {
        while !Task.isCancelled {
            await refreshSessions()
            try? await Task.sleep(for: .seconds(10))
        }
    }

    private func pollTeamsLoop() async {
        while !Task.isCancelled {
            await refreshTeams()
            try? await Task.sleep(for: .seconds(30))
        }
    }

    private func refreshHealth() async {
        do {
            health = try await client.health()
            lastError = health.ok ? nil : "unhealthy"
        } catch {
            health = HealthStatus(ok: false, port: client.baseURL.port, server: nil, source: nil)
            lastError = "unreachable"
        }
    }

    private func refreshSessions() async {
        do { sessions = try await client.sessions() } catch { sessions = [] }
    }

    private func refreshTeams() async {
        do { teams = try await client.teams() } catch { teams = TeamsStatus(count: 0) }
    }
}
