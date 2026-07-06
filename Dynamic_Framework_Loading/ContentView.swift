import SwiftUI

@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var manager = PluginManager()

    var body: some View {
        VStack(spacing: 20) {
            switch manager.state {
            case .idle:
                Button("Load Heavy Feature") {
                    Task { await manager.loadFeature(.lazyFeature) }
                }
                .buttonStyle(.borderedProminent)

            case .loading:
                ProgressView("Loading feature…")

            case .loaded(let identifier, let screen):
                screen
                Text(identifier)
                    .font(.footnote)
                    .foregroundStyle(.secondary)

            case .failed(let error):
                Label(error.localizedDescription, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.red)
                Button("Retry") {
                    Task { await manager.loadFeature(.lazyFeature) }
                }
            }
        }
        .padding()
        .animation(.default, value: manager.isLoaded)
    }
}

private extension PluginManager {
    var isLoaded: Bool {
        if case .loaded = state { return true }
        return false
    }
}

#Preview {
    ContentView()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
}
