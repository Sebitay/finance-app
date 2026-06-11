import SwiftUI
import SwiftData

@main
struct finance_appApp: App {
    @State private var authViewModel = AuthViewModel()
    @Environment(\.scenePhase) private var scenePhase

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
                }
            }
        }
    }
}
