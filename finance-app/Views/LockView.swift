import SwiftUI

struct LockView: View {
    @Environment(AuthViewModel.self) private var authViewModel

    var body: some View {
        ZStack {
            AppBackground()
        }
        .task {
            await authViewModel.bootstrap()
        }
    }
}
