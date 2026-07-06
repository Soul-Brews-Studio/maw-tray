import AppKit
import SwiftUI

@main
struct MawTray: App {
    @StateObject private var model: StatusViewModel

    init() {
        let viewModel = StatusViewModel()
        _model = StateObject(wrappedValue: viewModel)
        Task { @MainActor in viewModel.start() }
    }

    var body: some Scene {
        MenuBarExtra("MawTray", systemImage: model.isHealthy ? "cat.fill" : "cat") {
            VStack(alignment: .leading) {
                Text("maw serve \(model.isHealthy ? "🟢" : "🔴") \(model.portLabel)")
                if let error = model.lastError { Text(error).foregroundStyle(.secondary) }
            }
            Divider()
            Text("Sessions: \(model.sessionCount)")
            if model.sessions.isEmpty {
                Text("No sessions").foregroundStyle(.secondary)
            } else {
                ForEach(model.sessions.prefix(12)) { session in
                    Text("  \(session.name) (\(session.windows.count) windows)")
                }
                if model.sessions.count > 12 { Text("  …") }
            }
            Text("Teams: \(model.teams.count)")
            Divider()
            Button("Open Dashboard") { NSWorkspace.shared.open(model.client.dashboardURL) }
            Button("Preferences...") { NSWorkspace.shared.open(configDirectory()) }
            Button("Refresh Now") { model.refreshNow() }
            Divider()
            Button("Quit MawTray") { NSApplication.shared.terminate(nil) }
        }
    }

    private func configDirectory() -> URL {
        FileManager.default.homeDirectoryForCurrentUser.appending(path: ".config/maw-tray")
    }
}
