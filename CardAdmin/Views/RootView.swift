import SwiftUI

struct RootView: View {
    @StateObject private var api = AdminAPI.shared

    var body: some View {
        Group {
            if api.isLoggedIn {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .environmentObject(api)
    }
}
