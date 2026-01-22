import SwiftUI

struct AdminUsersView: View {
    @State private var users: [User] = []
    @State private var isLoading = true
    @State private var showAddSheet = false
    @State private var showDeleteConfirm = false
    @State private var newUser = NewUser()
    @State private var selectedUser: User?
    @State private var userToDelete: User?
    @State private var errorMessage: String?
    @State private var searchText: String = ""
    
    private let api = API.shared
    
    private var filteredUsers: [User] {
        if searchText.isEmpty {
            return users
        }
        let query = searchText.lowercased()
        return users.filter { user in
            user.username.lowercased().contains(query) ||
            user.role.rawValue.lowercased().contains(query)
        }
    }
    
    var body: some View {
        Group {
            if isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.5)
                    Text("Loading users...")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if users.isEmpty {
                ContentUnavailableView(
                    "No Users",
                    systemImage: "person.2.slash",
                    description: Text("No users found in the system")
                )
            } else if filteredUsers.isEmpty {
                ContentUnavailableView(
                    "No Results",
                    systemImage: "magnifyingglass",
                    description: Text("No users match \"\(searchText)\"")
                )
            } else {
                List {
                    ForEach(filteredUsers) { user in
                        UserRow(user: user)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedUser = user
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    userToDelete = user
                                    showDeleteConfirm = true
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                }
                #if os(iOS)
                .listStyle(.insetGrouped)
                #else
                .listStyle(.inset)
                #endif
            }
        }
        .navigationTitle("Users")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.large)
        #endif
        .searchable(text: $searchText, prompt: "Search users")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showAddSheet = true
                    newUser = NewUser()
                } label: {
                    Label("Add User", systemImage: "plus.circle.fill")
                }
                .tint(.blue)
            }
        }
        .refreshable {
            await loadUsers()
        }
        .task {
            await loadUsers()
        }
        .sheet(isPresented: $showAddSheet) {
            AddUserSheet(user: $newUser, isPresented: $showAddSheet) {
                Task { await loadUsers() }
            }
        }
        .sheet(item: $selectedUser) { user in
            EditUserSheet(user: user, onDismiss: {
                Task { await loadUsers() }
            }) {
                selectedUser = nil
            }
        }
        .alert("Delete User", isPresented: $showDeleteConfirm, presenting: userToDelete) { user in
            Button("Delete", role: .destructive) {
                Task { await deleteUser(user.id) }
            }
            Button("Cancel", role: .cancel) {}
        } message: { user in
            Text("Are you sure you want to delete \"\(user.username)\"? This action cannot be undone from the app.")
        }
    }
    
    private func loadUsers() async {
        isLoading = true
        do {
            let loadedUsers = try await api.getUsers()
            await MainActor.run {
                self.users = loadedUsers
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }
    
    private func deleteUser(_ userId: String) async {
        do {
            _ = try await api.deleteUser(id: userId)
            await loadUsers()
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
            }
        }
    }
}

// MARK: - User Row

struct UserRow: View {
    let user: User
    
    var body: some View {
        HStack(spacing: 16) {
            // Avatar
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: user.role == .admin ? [.purple, .pink] : [.blue, .cyan],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 50, height: 50)
                
                Text(String(user.username.prefix(1).uppercased()))
                    .font(.title2.bold())
                    .foregroundColor(.white)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(user.username)
                        .font(.headline)
                    
                    if !user.isActive {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundColor(.orange)
                            .font(.caption)
                    }
                }
                
                HStack(spacing: 8) {
                    // Role Badge
                    Text(user.role.rawValue.capitalized)
                        .font(.caption.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(user.role == .admin ? Color.purple.opacity(0.15) : Color.blue.opacity(0.15))
                        )
                        .foregroundColor(user.role == .admin ? .purple : .blue)
                    
                    // Status Badge
                    Text(user.isActive ? "Active" : "Inactive")
                        .font(.caption.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(user.isActive ? Color.green.opacity(0.15) : Color.red.opacity(0.15))
                        )
                        .foregroundColor(user.isActive ? .green : .red)
                }
                
                if let lastLogin = user.lastLogin {
                    Text("Last login: \(formatDate(lastLogin))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
    
    private func formatDate(_ dateString: String) -> String {
        guard let date = Date(iso8601String: dateString) else { return "Never" }
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - New User Model

struct NewUser {
    var username: String = ""
    var password: String = ""
    var role: UserRole = .user
}

// MARK: - Add User Sheet

struct AddUserSheet: View {
    @Binding var user: NewUser
    @Binding var isPresented: Bool
    let onDismiss: () -> Void
    
    @State private var isCreating = false
    @State private var errorMessage: String?
    
    private let api = API.shared
    
    var body: some View {
        NavigationStack {
            Form {
                if let errorMessage = errorMessage {
                    Section {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                            Text(errorMessage)
                                .foregroundColor(.red)
                        }
                    }
                }
                
                Section {
                    TextField("Username", text: $user.username)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        #endif
                    
                    SecureField("Password", text: $user.password)
                    
                    Picker("Role", selection: $user.role) {
                        ForEach(UserRole.allCases, id: \.self) { role in
                            HStack {
                                Image(systemName: role == .admin ? "shield.fill" : "person.fill")
                                Text(role.rawValue.capitalized)
                            }
                            .tag(role)
                        }
                    }
                } header: {
                    Text("User Details")
                }
            }
            .navigationTitle("Add User")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isPresented = false
                        errorMessage = nil
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        Task { await createUser() }
                    }
                    .disabled(user.username.isEmpty || user.password.isEmpty || isCreating)
                    .fontWeight(.semibold)
                }
            }
        }
    }
    
    private func createUser() async {
        isCreating = true
        errorMessage = nil
        
        do {
            _ = try await api.createUser(
                username: user.username,
                password: user.password,
                role: user.role
            )
            
            await MainActor.run {
                isPresented = false
                onDismiss()
                isCreating = false
            }
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
                isCreating = false
            }
        }
    }
}

// MARK: - Edit User Sheet

struct EditUserSheet: View {
    let user: User
    let onDismiss: () -> Void
    let onClose: () -> Void
    
    @State private var username: String
    @State private var role: UserRole
    @State private var isActive: Bool
    @State private var newPassword: String = ""
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var successMessage: String?
    
    private let api = API.shared
    
    init(user: User, onDismiss: @escaping () -> Void, onClose: @escaping () -> Void) {
        self.user = user
        self.onDismiss = onDismiss
        self.onClose = onClose
        self._username = State(initialValue: user.username)
        self._role = State(initialValue: user.role)
        self._isActive = State(initialValue: user.isActive)
    }
    
    private var hasChanges: Bool {
        username != user.username ||
        role != user.role ||
        isActive != user.isActive
    }
    
    var body: some View {
        NavigationStack {
            Form {
                if let errorMessage = errorMessage {
                    Section {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                            Text(errorMessage)
                                .foregroundColor(.red)
                        }
                    }
                }
                
                if let successMessage = successMessage {
                    Section {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text(successMessage)
                                .foregroundColor(.green)
                        }
                    }
                }
                
                Section {
                    TextField("Username", text: $username)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        #endif
                    
                    Picker("Role", selection: $role) {
                        ForEach(UserRole.allCases, id: \.self) { role in
                            HStack {
                                Image(systemName: role == .admin ? "shield.fill" : "person.fill")
                                Text(role.rawValue.capitalized)
                            }
                            .tag(role)
                        }
                    }
                    
                    Toggle("Active", isOn: $isActive)
                } header: {
                    Text("User Details")
                }
                
                Section {
                    SecureField("New Password", text: $newPassword)
                    
                    Button {
                        Task { await updatePassword() }
                    } label: {
                        HStack {
                            Text("Update Password")
                            Spacer()
                            if isSaving {
                                ProgressView()
                                    .scaleEffect(0.8)
                            }
                        }
                    }
                    .disabled(newPassword.isEmpty || newPassword.count < 6 || isSaving)
                } header: {
                    Text("Change Password")
                } footer: {
                    Text("Password must be at least 6 characters")
                }
                
                Section {
                    if let lastLogin = user.lastLogin {
                        HStack {
                            Text("Last Login")
                            Spacer()
                            Text(formatDate(lastLogin))
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    HStack {
                        Text("Created")
                        Spacer()
                        Text(formatDate(user.createdAt))
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text("Info")
                }
            }
            .navigationTitle("Edit User")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onClose()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task { await saveUser() }
                    }
                    .disabled(!hasChanges || username.isEmpty || isSaving)
                    .fontWeight(.semibold)
                }
            }
        }
    }
    
    private func formatDate(_ dateString: String) -> String {
        guard let date = Date(iso8601String: dateString) else { return "Unknown" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    private func updatePassword() async {
        isSaving = true
        errorMessage = nil
        successMessage = nil
        
        do {
            let response = try await api.updateUserPassword(id: user.id, newPassword: newPassword)
            
            await MainActor.run {
                if response.success {
                    successMessage = "Password updated successfully"
                    newPassword = ""
                } else {
                    errorMessage = response.error ?? "Failed to update password"
                }
                isSaving = false
            }
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
                isSaving = false
            }
        }
    }
    
    private func saveUser() async {
        isSaving = true
        errorMessage = nil
        
        do {
            _ = try await api.updateUser(
                id: user.id,
                username: username != user.username ? username : nil,
                role: role != user.role ? role.rawValue : nil,
                isActive: isActive != user.isActive ? isActive : nil
            )
            
            await MainActor.run {
                onDismiss()
                onClose()
                isSaving = false
            }
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
                isSaving = false
            }
        }
    }
}
