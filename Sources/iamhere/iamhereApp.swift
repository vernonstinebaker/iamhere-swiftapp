import SwiftUI

@main
struct iamhereApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        #if os(macOS)
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1200, height: 800)
        #endif
    }
}

struct ContentView: View {
    @StateObject private var authManager = AuthManager()
    
    var body: some View {
        Group {
            if authManager.isAuthenticated {
                MainTabView()
                    .environmentObject(authManager)
            } else {
                LoginView()
                    .environmentObject(authManager)
            }
        }
        #if os(macOS)
        .frame(minWidth: 800, minHeight: 600)
        #endif
    }
}

// MARK: - Auth Manager

@MainActor
class AuthManager: ObservableObject {
    @Published var currentUser: LoginUser?
    @Published var isAuthenticated: Bool = false
    
    private let api = API.shared
    
    init() {
        checkAuth()
    }
    
    func checkAuth() {
        currentUser = api.getCurrentUser()
        isAuthenticated = api.isAuthenticated()
    }
    
    func login(username: String, password: String) async throws {
        let response = try await api.login(username: username, password: password)
        
        guard response.success,
              let token = response.token,
              let user = response.user else {
            throw NSError(domain: "AuthError", code: 0, userInfo: [
                NSLocalizedDescriptionKey: response.error ?? "Login failed"
            ])
        }
        
        api.setAuth(token: token, user: user)
        checkAuth()
    }
    
    func logout() {
        Task {
            await api.logoutWithAudit()
            checkAuth()
        }
    }
}
