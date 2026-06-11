import SwiftUI
import SwiftData

@main
struct finance_appApp: App {
    @State private var authViewModel = AuthViewModel()
    @Environment(\.scenePhase) private var scenePhase

    private let modelContainer: ModelContainer = {
        let schema = Schema([Category.self, Transaction.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            Group {
                switch authViewModel.state {
                case .bootstrapping:
                    LockView()
                case .unauthenticated:
                    LoginView()
                case .authenticated:
                    ContentView()
                }
            }
            .environment(authViewModel)
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .background {
                    authViewModel.lock()
                } else if newPhase == .active {
                    Task { await authViewModel.unlock() }
                }
            }
        }
        .modelContainer(modelContainer)
    }
}
