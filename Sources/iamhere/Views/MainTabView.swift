import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var authManager: AuthManager
    
    var body: some View {
        TabView {
            DashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "square.grid.2x2.fill")
                }
            
            HistoryView()
                .tabItem {
                    Label("History", systemImage: "clock.fill")
                }
            
            if authManager.currentUser?.role == .admin {
                NavigationStack {
                    AdminUsersView()
                }
                .tabItem {
                    Label("Users", systemImage: "person.2.fill")
                }
                
                NavigationStack {
                    AdminDesksView()
                }
                .tabItem {
                    Label("Desks", systemImage: "desktopcomputer")
                }
                
                NavigationStack {
                    AdminZonesView()
                }
                .tabItem {
                    Label("Zones", systemImage: "mappin.and.ellipse")
                }
                
                NavigationStack {
                    AdminReportsView()
                }
                .tabItem {
                    Label("Reports", systemImage: "chart.bar.fill")
                }
            }
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .tint(.blue)
    }
}

// MARK: - Settings View

struct SettingsView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var showLogoutConfirm = false
    @State private var serverAddress: String = API.shared.baseURL
    @State private var showServerChanged = false
    @State private var isTestingConnection = false
    @State private var connectionTestResult: (success: Bool, message: String)?
    
    var body: some View {
        NavigationStack {
            List {
                // User Profile Section
                Section {
                    HStack(spacing: 16) {
                        // Avatar
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: authManager.currentUser?.role == .admin ? [.purple, .pink] : [.blue, .cyan],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 60, height: 60)
                            
                            Text(String(authManager.currentUser?.username.prefix(1).uppercased() ?? "U"))
                                .font(.title.bold())
                                .foregroundColor(.white)
                        }
                        
                        VStack(alignment: .leading, spacing: 6) {
                            Text(authManager.currentUser?.username ?? "Unknown")
                                .font(.title3.bold())
                            
                            HStack(spacing: 8) {
                                Image(systemName: authManager.currentUser?.role == .admin ? "shield.fill" : "person.fill")
                                    .font(.caption)
                                Text(authManager.currentUser?.role.rawValue.capitalized ?? "User")
                                    .font(.caption)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(authManager.currentUser?.role == .admin ? Color.purple.opacity(0.15) : Color.blue.opacity(0.15))
                            )
                            .foregroundColor(authManager.currentUser?.role == .admin ? .purple : .blue)
                        }
                    }
                    .padding(.vertical, 8)
                } header: {
                    Text("Account")
                }
                
                // Server Section
                Section {
                    TextField("Server Address", text: $serverAddress)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        #endif
                        .onSubmit {
                            saveServerAddress()
                        }
                    
                    HStack {
                        if serverAddress != API.shared.baseURL {
                            Button("Save") {
                                saveServerAddress()
                            }
                            .buttonStyle(.borderedProminent)
                            
                            Spacer()
                        }
                        
                        Button {
                            testConnection()
                        } label: {
                            HStack {
                                if isTestingConnection {
                                    ProgressView()
                                        .scaleEffect(0.8)
                                } else {
                                    Image(systemName: "antenna.radiowaves.left.and.right")
                                }
                                Text(isTestingConnection ? "Testing..." : "Test Connection")
                            }
                        }
                        .buttonStyle(.bordered)
                        .disabled(serverAddress.isEmpty || isTestingConnection)
                    }
                } header: {
                    Text("Server")
                } footer: {
                    if let result = connectionTestResult {
                        HStack {
                            Image(systemName: result.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundColor(result.success ? .green : .red)
                            Text(result.message)
                        }
                    } else {
                        Text("Example: http://192.168.1.100:3001")
                    }
                }
                
                // App Info Section
                Section {
                    HStack {
                        Label("Version", systemImage: "info.circle")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text("About")
                }
                
                // Logout Section
                Section {
                    Button(role: .destructive) {
                        showLogoutConfirm = true
                    } label: {
                        HStack {
                            Image(systemName: "arrow.right.square.fill")
                            Text("Sign Out")
                        }
                    }
                }
            }
            #if os(iOS)
            .listStyle(.insetGrouped)
            #else
            .listStyle(.inset)
            #endif
            .navigationTitle("Settings")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.large)
            #endif
            .alert("Sign Out", isPresented: $showLogoutConfirm) {
                Button("Sign Out", role: .destructive) {
                    authManager.logout()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Are you sure you want to sign out?")
            }
            .alert("Server Updated", isPresented: $showServerChanged) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Server address has been updated. You may need to sign out and sign back in for changes to take effect.")
            }
        }
    }
    
    private func saveServerAddress() {
        let trimmed = serverAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty && trimmed != API.shared.baseURL {
            API.shared.baseURL = trimmed
            serverAddress = trimmed
            connectionTestResult = nil
            showServerChanged = true
        }
    }
    
    private func testConnection() {
        isTestingConnection = true
        connectionTestResult = nil
        
        // Test using the current input (save first if different)
        let testURL = serverAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        let originalURL = API.shared.baseURL
        
        if testURL != originalURL {
            API.shared.baseURL = testURL
        }
        
        Task {
            let result = await API.shared.testConnection()
            await MainActor.run {
                connectionTestResult = result
                isTestingConnection = false
                // Keep the URL if test was successful
                if !result.success && testURL != originalURL {
                    API.shared.baseURL = originalURL
                }
            }
        }
    }
}
