import Foundation

// MARK: - API Client

/// Non-actor API client that manages network requests
/// Auth state is stored directly in UserDefaults for synchronous access
public class API {
    public static let shared = API()
    
    private static let defaultBaseURL = "http://localhost:3001"
    private static let serverAddressKey = "server_address"
    
    private let session: URLSession
    
    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        self.session = URLSession(configuration: config)
    }
    
    // MARK: - Server Address
    
    public var baseURL: String {
        get {
            UserDefaults.standard.string(forKey: Self.serverAddressKey) ?? Self.defaultBaseURL
        }
        set {
            UserDefaults.standard.set(newValue, forKey: Self.serverAddressKey)
        }
    }
    
    public static var defaultURL: String {
        defaultBaseURL
    }
    
    // MARK: - Auth State (Synchronous)
    
    private var token: String? {
        UserDefaults.standard.string(forKey: "auth_token")
    }
    
    public func getCurrentUser() -> LoginUser? {
        guard let data = UserDefaults.standard.data(forKey: "user_info"),
              let user = try? JSONDecoder().decode(LoginUser.self, from: data) else {
            return nil
        }
        return user
    }
    
    public func setAuth(token: String, user: LoginUser) {
        UserDefaults.standard.set(token, forKey: "auth_token")
        if let data = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(data, forKey: "user_info")
        }
    }
    
    public func isAuthenticated() -> Bool {
        token != nil
    }
    
    public func isAdmin() -> Bool {
        getCurrentUser()?.role == .admin
    }
    
    public func logout() {
        UserDefaults.standard.removeObject(forKey: "auth_token")
        UserDefaults.standard.removeObject(forKey: "user_info")
    }
    
    /// Logs out the user and records it in the audit log
    /// Call this instead of logout() when the user explicitly logs out
    public func logoutWithAudit() async {
        // Try to call the server logout endpoint to record in audit log
        // Ignore errors - we'll clear local auth regardless
        do {
            let _: LogoutResponse = try await request("/rpc/logout_user", method: "POST", body: Optional<EmptyBody>.none)
        } catch {
            // Ignore - server may be unreachable but we should still logout locally
        }
        
        // Clear local auth state
        logout()
    }
    
    // MARK: - Network Request
    
    private func request<T: Decodable, B: Encodable>(
        _ endpoint: String,
        method: String = "GET",
        body: B?,
        query: [String: String]? = nil
    ) async throws -> T {
        var components = URLComponents(string: baseURL + endpoint)
        
        if let query = query {
            components?.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        
        guard let url = components?.url else {
            throw APIError(message: "Invalid URL", statusCode: 0)
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // PostgREST requires Prefer header to return created/updated records
        if method == "POST" || method == "PATCH" {
            request.setValue("return=representation", forHTTPHeaderField: "Prefer")
        }
        
        if let token = token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        if let body = body {
            request.httpBody = try JSONEncoder().encode(body)
        }
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError(message: "Invalid response", statusCode: 0)
        }
        
        guard 200...299 ~= httpResponse.statusCode else {
            let errorMessage = try? JSONDecoder().decode([String: String].self, from: data)
            throw APIError(
                message: errorMessage?["message"] ?? errorMessage?["error"] ?? "Request failed",
                statusCode: httpResponse.statusCode
            )
        }
        
        return try JSONDecoder().decode(T.self, from: data)
    }
    
    // Overload for requests without body
    private func request<T: Decodable>(
        _ endpoint: String,
        method: String = "GET",
        query: [String: String]? = nil
    ) async throws -> T {
        try await request(endpoint, method: method, body: Optional<EmptyBody>.none, query: query)
    }
    
    // MARK: - Auth Endpoints
    
    public func login(username: String, password: String) async throws -> LoginResponse {
        try await request(
            "/rpc/login_user",
            method: "POST",
            body: LoginRequest(p_username: username, p_password: password)
        )
    }
    
    // MARK: - Desk Endpoints
    
    public func getDesks(isActive: Bool? = nil, zone: String? = nil) async throws -> [Desk] {
        var query: [String: String] = [
            "deleted_at": "is.null"  // Exclude soft-deleted desks
        ]
        if let isActive = isActive {
            query["is_active"] = "eq.\(isActive)"
        }
        if let zone = zone {
            query["zone"] = "eq.\(zone)"
        }
        return try await request("/desks", query: query.isEmpty ? nil : query)
    }
    
    public func createDesk(name: String, zone: String, description: String?, isActive: Bool = true) async throws -> [Desk] {
        try await request(
            "/desks",
            method: "POST",
            body: CreateDeskRequest(name: name, zone: zone, description: description, is_active: isActive),
            query: ["select": "*"]
        )
    }
    
    public func updateDesk(id: String, name: String? = nil, zone: String? = nil, description: String? = nil, isActive: Bool? = nil) async throws -> [Desk] {
        try await request(
            "/desks",
            method: "PATCH",
            body: UpdateDeskRequest(name: name, zone: zone, description: description, is_active: isActive, deleted_at: nil),
            query: ["id": "eq.\(id)", "select": "*"]
        )
    }
    
    public func deleteDesk(id: String) async throws -> [Desk] {
        try await request(
            "/desks",
            method: "PATCH",
            body: UpdateDeskRequest(name: nil, zone: nil, description: nil, is_active: nil, deleted_at: Date().iso8601String),
            query: ["id": "eq.\(id)", "select": "*"]
        )
    }
    
    // MARK: - Check-In Endpoints
    
    public func checkIn(deskId: String, forceCheckout: Bool = false) async throws -> CheckInResponse {
        try await request(
            "/rpc/check_in_user",
            method: "POST",
            body: CheckInRequest(p_desk_id: deskId, p_force_checkout: forceCheckout)
        )
    }
    
    public func checkOut(checkInId: String? = nil) async throws -> CheckOutResponse {
        try await request(
            "/rpc/check_out_user",
            method: "POST",
            body: CheckOutRequest(p_check_in_id: checkInId)
        )
    }
    
    public func getStatus(userId: String? = nil) async throws -> UserStatusResponse {
        try await request(
            "/rpc/get_user_status",
            method: "POST",
            body: UserStatusRequest(p_user_id: userId)
        )
    }
    
    public func getActiveCheckIns() async throws -> [CheckIn] {
        try await request("/v_active_check_ins")
    }
    
    public func getCheckInHistory(userId: String? = nil) async throws -> [CheckIn] {
        var query: [String: String] = ["order": "check_in_time.desc"]
        if let id = userId {
            query["user_id"] = "eq.\(id)"
        }
        return try await request("/v_check_in_history", query: query)
    }
    
    // MARK: - User Endpoints
    
    public func getUsers(role: String? = nil, isActive: Bool? = nil) async throws -> [User] {
        var query: [String: String] = [
            "order": "username",
            "deleted_at": "is.null"  // Exclude soft-deleted users
        ]
        if let role = role {
            query["role"] = "eq.\(role)"
        }
        if let isActive = isActive {
            query["is_active"] = "eq.\(isActive)"
        }
        return try await request("/users", query: query)
    }
    
    public func createUser(username: String, password: String, role: UserRole = .user) async throws -> RegisterUserResponse {
        try await request(
            "/rpc/register_user",
            method: "POST",
            body: RegisterUserRequest(p_username: username, p_password: password, p_role: role.rawValue)
        )
    }
    
    public func updateUser(id: String, username: String? = nil, role: String? = nil, isActive: Bool? = nil) async throws -> [User] {
        try await request(
            "/users",
            method: "PATCH",
            body: UpdateUserRequest(username: username, role: role, is_active: isActive, deleted_at: nil),
            query: ["id": "eq.\(id)", "select": "*"]
        )
    }
    
    public func deleteUser(id: String) async throws -> [User] {
        try await request(
            "/users",
            method: "PATCH",
            body: UpdateUserRequest(username: nil, role: nil, is_active: nil, deleted_at: Date().iso8601String),
            query: ["id": "eq.\(id)", "select": "*"]
        )
    }
    
    public func updateUserPassword(id: String, newPassword: String) async throws -> UpdatePasswordResponse {
        try await request(
            "/rpc/update_user_password",
            method: "POST",
            body: UpdatePasswordRequest(p_user_id: id, p_new_password: newPassword)
        )
    }
    
    // MARK: - Zone Endpoints
    
    public func getZones(isActive: Bool? = nil) async throws -> [Zone] {
        var query: [String: String] = [
            "order": "name",
            "deleted_at": "is.null"
        ]
        if let isActive = isActive {
            query["is_active"] = "eq.\(isActive)"
        }
        return try await request("/zones", query: query)
    }
    
    public func createZone(name: String, description: String?, isActive: Bool = true) async throws -> [Zone] {
        try await request(
            "/zones",
            method: "POST",
            body: CreateZoneRequest(name: name, description: description, is_active: isActive),
            query: ["select": "*"]
        )
    }
    
    public func updateZone(id: String, name: String? = nil, description: String? = nil, isActive: Bool? = nil) async throws -> [Zone] {
        try await request(
            "/zones",
            method: "PATCH",
            body: UpdateZoneRequest(name: name, description: description, is_active: isActive, deleted_at: nil),
            query: ["id": "eq.\(id)", "select": "*"]
        )
    }
    
    public func deleteZone(id: String) async throws -> [Zone] {
        try await request(
            "/zones",
            method: "PATCH",
            body: UpdateZoneRequest(name: nil, description: nil, is_active: nil, deleted_at: Date().iso8601String),
            query: ["id": "eq.\(id)", "select": "*"]
        )
    }
    
    // MARK: - Audit Log Endpoints
    
    public func getAuditLogs(actionType: String? = nil, entityType: String? = nil, limit: Int = 100) async throws -> [AuditLog] {
        var query: [String: String] = ["order": "created_at.desc", "limit": String(limit)]
        if let action = actionType {
            query["action_type"] = "eq.\(action)"
        }
        if let entity = entityType {
            query["entity_type"] = "eq.\(entity)"
        }
        return try await request("/v_audit_logs", query: query)
    }
    
    // MARK: - Server Test
    
    /// Tests connection to the server by making a simple request
    /// Returns a result with success/failure and optional error message
    public func testConnection() async -> (success: Bool, message: String) {
        do {
            // Try to fetch desks (a simple endpoint that doesn't require auth)
            // PostgREST returns an empty array if no auth, which is fine for testing connectivity
            guard let url = URL(string: baseURL + "/desks?limit=1") else {
                return (false, "Invalid server URL")
            }
            
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.timeoutInterval = 10
            
            let (_, response) = try await session.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                return (false, "Invalid response from server")
            }
            
            if 200...299 ~= httpResponse.statusCode {
                return (true, "Connected successfully")
            } else if httpResponse.statusCode == 401 {
                // 401 means server is reachable but requires auth - that's OK for a connection test
                return (true, "Connected (authentication required)")
            } else {
                return (false, "Server returned status \(httpResponse.statusCode)")
            }
        } catch let error as URLError {
            switch error.code {
            case .notConnectedToInternet:
                return (false, "No internet connection")
            case .timedOut:
                return (false, "Connection timed out")
            case .cannotFindHost:
                return (false, "Cannot find server")
            case .cannotConnectToHost:
                return (false, "Cannot connect to server")
            default:
                return (false, "Connection failed: \(error.localizedDescription)")
            }
        } catch {
            return (false, "Connection failed: \(error.localizedDescription)")
        }
    }
}

// MARK: - Helper Types

private struct EmptyBody: Encodable {}
