import SwiftUI

struct ContentView: View {
    @Environment(AuthViewModel.self) private var authViewModel

    var body: some View {
        ZStack {
            AppBackground()

            VStack {
                Text("App Principal")
                Button("Cerrar sesión") {
                    authViewModel.logout()
                }
            }
        }
    }
}
