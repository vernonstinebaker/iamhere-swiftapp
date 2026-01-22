import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var username: String = ""
    @State private var password: String = ""
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    @State private var showServerSettings: Bool = false
    @State private var serverAddress: String = API.shared.baseURL
    @State private var isTestingConnection: Bool = false
    @State private var connectionTestResult: (success: Bool, message: String)?
    @FocusState private var usernameFocused: Bool
    @FocusState private var passwordFocused: Bool
    
    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 0) {
                    Spacer(minLength: geometry.size.height * 0.1)
                    
                    // Logo and Title
                    VStack(spacing: 16) {
                        // Animated Logo
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [.blue, .purple],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 100, height: 100)
                                .shadow(color: .blue.opacity(0.4), radius: 20, x: 0, y: 10)
                            
                            Image(systemName: "person.crop.circle.badge.checkmark")
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 50, height: 50)
                                .foregroundColor(.white)
                        }
                        
                        VStack(spacing: 4) {
                            Text("iamhere")
                                .font(.largeTitle.bold())
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [.blue, .purple],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                            
                            Text("Desk Check-in System")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.bottom, 40)
                    
                    // Login Form
                    VStack(spacing: 20) {
                        // Error Message
                        if let errorMessage = errorMessage {
                            HStack(spacing: 10) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                Text(errorMessage)
                                    .font(.callout)
                            }
                            .foregroundColor(.red)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.red.opacity(0.1))
                            )
                        }
                        
                        // Username Field
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Username")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            
                            HStack {
                                Image(systemName: "person.fill")
                                    .foregroundColor(.gray)
                                TextField("Enter your username", text: $username)
                                    .autocorrectionDisabled()
                                    #if os(iOS)
                                    .textInputAutocapitalization(.never)
                                    .keyboardType(.default)
                                    #endif
                                    .focused($usernameFocused)
                            }
                            .padding()
                            .background(Color.tertiaryBackground)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(usernameFocused ? Color.blue : Color.clear, lineWidth: 2)
                            )
                        }
                        
                        // Password Field
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Password")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            
                            HStack {
                                Image(systemName: "lock.fill")
                                    .foregroundColor(.gray)
                                SecureField("Enter your password", text: $password)
                                    .focused($passwordFocused)
                            }
                            .padding()
                            .background(Color.tertiaryBackground)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(passwordFocused ? Color.blue : Color.clear, lineWidth: 2)
                            )
                        }
                        
                        // Login Button
                        Button(action: handleLogin) {
                            HStack(spacing: 10) {
                                if isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                } else {
                                    Image(systemName: "arrow.right.circle.fill")
                                }
                                Text(isLoading ? "Signing in..." : "Sign In")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                LinearGradient(
                                    colors: canLogin ? [.blue, .purple] : [.gray, .gray],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .foregroundColor(.white)
                            .cornerRadius(12)
                            .shadow(color: canLogin ? .blue.opacity(0.3) : .clear, radius: 10, x: 0, y: 5)
                        }
                        .disabled(!canLogin || isLoading)
                    }
                    .padding(.horizontal, 32)
                    .padding(.vertical, 24)
                    .background(Color.cardBackground)
                    .cornerRadius(24)
                    .shadow(color: .black.opacity(0.1), radius: 20, x: 0, y: 10)
                    .padding(.horizontal, 24)
                    
                    // Server Settings Button
                    Button {
                        showServerSettings = true
                    } label: {
                        HStack {
                            Image(systemName: "server.rack")
                            Text("Server: \(displayServerAddress)")
                                .lineLimit(1)
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                    .padding(.top, 16)
                    
                    Spacer(minLength: geometry.size.height * 0.1)
                }
                .frame(minHeight: geometry.size.height)
            }
        }
        .background(
            LinearGradient(
                colors: [Color.secondaryBackground, Color.cardBackground],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        )
        .sheet(isPresented: $showServerSettings) {
            NavigationStack {
                Form {
                    Section {
                        TextField("Server Address", text: $serverAddress)
                            .autocorrectionDisabled()
                            #if os(iOS)
                            .textInputAutocapitalization(.never)
                            .keyboardType(.URL)
                            #endif
                        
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
                        .disabled(serverAddress.isEmpty || isTestingConnection)
                    } header: {
                        Text("API Server")
                    } footer: {
                        if let result = connectionTestResult {
                            HStack {
                                Image(systemName: result.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundColor(result.success ? .green : .red)
                                Text(result.message)
                            }
                            .font(.caption)
                        } else {
                            Text("Example: http://192.168.1.100:3001")
                        }
                    }
                }
                .navigationTitle("Server Settings")
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            serverAddress = API.shared.baseURL
                            connectionTestResult = nil
                            showServerSettings = false
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            let trimmed = serverAddress.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !trimmed.isEmpty {
                                API.shared.baseURL = trimmed
                                serverAddress = trimmed
                            }
                            connectionTestResult = nil
                            showServerSettings = false
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }
    
    private func testConnection() {
        isTestingConnection = true
        connectionTestResult = nil
        
        // Temporarily set the URL to test
        let originalURL = API.shared.baseURL
        let testURL = serverAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        API.shared.baseURL = testURL
        
        Task {
            let result = await API.shared.testConnection()
            await MainActor.run {
                connectionTestResult = result
                isTestingConnection = false
                // Restore original URL (will be saved if user clicks Save)
                API.shared.baseURL = originalURL
            }
        }
    }
    
    private var displayServerAddress: String {
        let url = API.shared.baseURL
        // Remove http:// or https:// prefix for display
        if url.hasPrefix("http://") {
            return String(url.dropFirst(7))
        } else if url.hasPrefix("https://") {
            return String(url.dropFirst(8))
        }
        return url
    }
    
    private var canLogin: Bool {
        !username.isEmpty && !password.isEmpty
    }
    
    private func handleLogin() {
        Task {
            isLoading = true
            errorMessage = nil
            
            do {
                try await authManager.login(username: username, password: password)
            } catch {
                errorMessage = error.localizedDescription
            }
            
            isLoading = false
        }
    }
}
