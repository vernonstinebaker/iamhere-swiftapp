import XCTest
@testable import iamhere

final class APIClientTests: XCTestCase {
    
    let api = API.shared
    
    override func setUp() {
        super.setUp()
        // Clear any stored credentials before each test
        UserDefaults.standard.removeObject(forKey: "auth_token")
        UserDefaults.standard.removeObject(forKey: "user_info")
    }
    
    override func tearDown() {
        // Clean up after each test
        UserDefaults.standard.removeObject(forKey: "auth_token")
        UserDefaults.standard.removeObject(forKey: "user_info")
        super.tearDown()
    }
    
    // MARK: - Authentication State Tests
    
    func testLogoutClearsCredentials() {
        let defaults = UserDefaults.standard
        
        // Set some credentials
        defaults.set("test-token", forKey: "auth_token")
        defaults.set(Data("test-user".utf8), forKey: "user_info")
        
        // Logout
        api.logout()
        
        // Verify cleared
        XCTAssertNil(defaults.string(forKey: "auth_token"))
        XCTAssertNil(defaults.data(forKey: "user_info"))
    }
    
    func testGetCurrentUser() {
        let defaults = UserDefaults.standard
        
        let testUser = LoginUser(id: "123", username: "testuser", role: .admin)
        let userData = try? JSONEncoder().encode(testUser)
        
        defaults.set("test-token", forKey: "auth_token")
        defaults.set(userData, forKey: "user_info")
        
        let retrievedUser = api.getCurrentUser()
        
        XCTAssertNotNil(retrievedUser)
        XCTAssertEqual(retrievedUser?.username, "testuser")
        XCTAssertEqual(retrievedUser?.role, .admin)
    }
    
    func testGetCurrentUserReturnsNilWhenNoUser() {
        let retrievedUser = api.getCurrentUser()
        XCTAssertNil(retrievedUser)
    }
    
    func testIsAuthenticated() {
        let defaults = UserDefaults.standard
        
        // Not authenticated
        XCTAssertFalse(api.isAuthenticated())
        
        // Authenticated
        defaults.set("test-token", forKey: "auth_token")
        XCTAssertTrue(api.isAuthenticated())
    }
    
    func testIsAdmin() {
        let defaults = UserDefaults.standard
        
        // No user = not admin
        XCTAssertFalse(api.isAdmin())
        
        // Regular user
        let regularUser = LoginUser(id: "123", username: "user", role: .user)
        let regularData = try? JSONEncoder().encode(regularUser)
        defaults.set(regularData, forKey: "user_info")
        XCTAssertFalse(api.isAdmin())
        
        // Admin user
        let adminUser = LoginUser(id: "456", username: "admin", role: .admin)
        let adminData = try? JSONEncoder().encode(adminUser)
        defaults.set(adminData, forKey: "user_info")
        XCTAssertTrue(api.isAdmin())
    }
    
    func testSetAuth() {
        let defaults = UserDefaults.standard
        
        let testUser = LoginUser(id: "test-id", username: "testuser", role: .user)
        api.setAuth(token: "test-token-123", user: testUser)
        
        XCTAssertEqual(defaults.string(forKey: "auth_token"), "test-token-123")
        
        let retrievedUser = api.getCurrentUser()
        XCTAssertEqual(retrievedUser?.id, "test-id")
        XCTAssertEqual(retrievedUser?.username, "testuser")
        XCTAssertEqual(retrievedUser?.role, .user)
    }
    
    // MARK: - Duration Formatting Tests
    
    func testDurationFormatting() {
        // 60 seconds = 1m
        XCTAssertEqual(formatDuration(60), "1m")
        
        // 3600 seconds = 1h 0m
        XCTAssertEqual(formatDuration(3600), "1h 0m")
        
        // 3665 seconds = 1h 1m
        XCTAssertEqual(formatDuration(3665), "1h 1m")
        
        // 0 seconds = 0m
        XCTAssertEqual(formatDuration(0), "0m")
        
        // 7265 seconds = 2h 1m
        XCTAssertEqual(formatDuration(7265), "2h 1m")
    }
    
    private func formatDuration(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }
    
    // MARK: - Date Formatting Tests
    
    func testDateFromISO8601() {
        let dateString = "2024-01-21T10:30:00Z"
        let date = Date(iso8601String: dateString)
        
        XCTAssertNotNil(date)
    }
    
    func testDateFromISO8601WithFractionalSeconds() {
        let dateString = "2024-01-21T10:30:00.123Z"
        let date = Date(iso8601String: dateString)
        
        XCTAssertNotNil(date)
    }
    
    func testDateToISO8601() {
        let date = Date()
        let string = date.iso8601String
        
        XCTAssertFalse(string.isEmpty)
        XCTAssertTrue(string.contains("T"))
    }
    
    // MARK: - Error Tests
    
    func testAPIErrorInitialization() {
        let error = APIError(
            message: "Test error",
            statusCode: 404
        )
        
        XCTAssertEqual(error.message, "Test error")
        XCTAssertEqual(error.statusCode, 404)
    }
    
    func testAPIErrorLocalizedDescription() {
        let error = APIError(
            message: "Not found",
            statusCode: 404
        )
        
        XCTAssertEqual(error.errorDescription, "Not found")
    }
    
    // MARK: - Request Body Encoding Tests
    
    func testLoginRequestEncoding() throws {
        let request = LoginRequest(p_username: "testuser", p_password: "testpass")
        let data = try JSONEncoder().encode(request)
        let decoded = try JSONDecoder().decode(LoginRequest.self, from: data)
        
        XCTAssertEqual(decoded.p_username, "testuser")
        XCTAssertEqual(decoded.p_password, "testpass")
    }
    
    func testCheckInRequestEncoding() throws {
        let request = CheckInRequest(p_desk_id: "desk-123", p_force_checkout: true)
        let data = try JSONEncoder().encode(request)
        let decoded = try JSONDecoder().decode(CheckInRequest.self, from: data)
        
        XCTAssertEqual(decoded.p_desk_id, "desk-123")
        XCTAssertTrue(decoded.p_force_checkout)
    }
    
    func testCheckOutRequestEncoding() throws {
        let request = CheckOutRequest(p_check_in_id: "checkin-456")
        let data = try JSONEncoder().encode(request)
        let decoded = try JSONDecoder().decode(CheckOutRequest.self, from: data)
        
        XCTAssertEqual(decoded.p_check_in_id, "checkin-456")
    }
    
    func testUserStatusRequestEncoding() throws {
        let request = UserStatusRequest(p_user_id: "user-789")
        let data = try JSONEncoder().encode(request)
        let decoded = try JSONDecoder().decode(UserStatusRequest.self, from: data)
        
        XCTAssertEqual(decoded.p_user_id, "user-789")
    }
    
    func testRegisterUserRequestEncoding() throws {
        let request = RegisterUserRequest(p_username: "newuser", p_password: "pass123", p_role: "admin")
        let data = try JSONEncoder().encode(request)
        let decoded = try JSONDecoder().decode(RegisterUserRequest.self, from: data)
        
        XCTAssertEqual(decoded.p_username, "newuser")
        XCTAssertEqual(decoded.p_password, "pass123")
        XCTAssertEqual(decoded.p_role, "admin")
    }
    
    func testCreateDeskRequestEncoding() throws {
        let request = CreateDeskRequest(name: "Desk 1", zone: "Zone A", description: "A nice desk", is_active: true)
        let data = try JSONEncoder().encode(request)
        let decoded = try JSONDecoder().decode(CreateDeskRequest.self, from: data)
        
        XCTAssertEqual(decoded.name, "Desk 1")
        XCTAssertEqual(decoded.zone, "Zone A")
        XCTAssertEqual(decoded.description, "A nice desk")
        XCTAssertTrue(decoded.is_active)
    }
    
    func testUpdateDeskRequestEncoding() throws {
        let request = UpdateDeskRequest(name: "Updated Desk", zone: nil, description: nil, is_active: false, deleted_at: nil)
        let data = try JSONEncoder().encode(request)
        let decoded = try JSONDecoder().decode(UpdateDeskRequest.self, from: data)
        
        XCTAssertEqual(decoded.name, "Updated Desk")
        XCTAssertNil(decoded.zone)
        XCTAssertFalse(decoded.is_active ?? true)
    }
    
    func testUpdateUserRequestEncoding() throws {
        let request = UpdateUserRequest(username: nil, role: "admin", is_active: true, deleted_at: nil)
        let data = try JSONEncoder().encode(request)
        let decoded = try JSONDecoder().decode(UpdateUserRequest.self, from: data)
        
        XCTAssertNil(decoded.username)
        XCTAssertEqual(decoded.role, "admin")
        XCTAssertTrue(decoded.is_active ?? false)
    }
    
    // MARK: - Server URL Tests
    
    func testServerURLPersistence() {
        let defaults = UserDefaults.standard
        let originalURL = api.baseURL
        
        // Set a custom URL
        api.baseURL = "http://test.example.com:4000"
        XCTAssertEqual(api.baseURL, "http://test.example.com:4000")
        
        // Verify it persists in UserDefaults
        XCTAssertEqual(defaults.string(forKey: "server_address"), "http://test.example.com:4000")
        
        // Restore original
        if originalURL == API.defaultURL {
            defaults.removeObject(forKey: "server_address")
        } else {
            api.baseURL = originalURL
        }
    }
    
    func testServerURLDefaultValue() {
        let defaults = UserDefaults.standard
        
        // Clear any stored value
        defaults.removeObject(forKey: "server_address")
        
        // Should return default
        XCTAssertEqual(api.baseURL, API.defaultURL)
        XCTAssertEqual(api.baseURL, "http://localhost:3001")
    }
    
    func testDefaultURLConstant() {
        XCTAssertEqual(API.defaultURL, "http://localhost:3001")
    }
}

// MARK: - Integration Tests (require running backend)

final class APIIntegrationTests: XCTestCase {
    
    let api = API.shared
    
    override func setUp() {
        super.setUp()
        UserDefaults.standard.removeObject(forKey: "auth_token")
        UserDefaults.standard.removeObject(forKey: "user_info")
    }
    
    override func tearDown() {
        // Clean up - logout
        api.logout()
        super.tearDown()
    }
    
    // MARK: - Login Integration Tests
    
    func testLoginWithValidCredentials() async throws {
        let response = try await api.login(username: "admin", password: "your-password")
        
        XCTAssertTrue(response.success, "Login should succeed")
        XCTAssertNotNil(response.token, "Token should be returned")
        XCTAssertNotNil(response.user, "User should be returned")
        XCTAssertEqual(response.user?.username, "admin")
        XCTAssertEqual(response.user?.role, .admin)
    }
    
    func testLoginWithInvalidCredentials() async throws {
        let response = try await api.login(username: "admin", password: "wrong-password")
        
        XCTAssertFalse(response.success, "Login should fail")
        XCTAssertNil(response.token, "No token should be returned")
        XCTAssertNotNil(response.error, "Error message should be returned")
    }
    
    func testLoginAndSetAuth() async throws {
        let response = try await api.login(username: "admin", password: "your-password")
        
        guard response.success, let token = response.token, let user = response.user else {
            XCTFail("Login failed")
            return
        }
        
        api.setAuth(token: token, user: user)
        
        XCTAssertTrue(api.isAuthenticated())
        XCTAssertTrue(api.isAdmin())
        XCTAssertEqual(api.getCurrentUser()?.username, "admin")
    }
    
    // MARK: - Desk Integration Tests
    
    func testGetDesks() async throws {
        // Login first
        let loginResponse = try await api.login(username: "admin", password: "your-password")
        guard loginResponse.success, let token = loginResponse.token, let user = loginResponse.user else {
            XCTFail("Login failed")
            return
        }
        api.setAuth(token: token, user: user)
        
        // Get desks
        let desks = try await api.getDesks()
        
        XCTAssertFalse(desks.isEmpty, "Should have at least one desk")
        
        let firstDesk = desks[0]
        XCTAssertFalse(firstDesk.id.isEmpty)
        XCTAssertFalse(firstDesk.name.isEmpty)
        XCTAssertFalse(firstDesk.zone.isEmpty)
    }
    
    func testGetActiveDesks() async throws {
        // Login first
        let loginResponse = try await api.login(username: "admin", password: "your-password")
        guard loginResponse.success, let token = loginResponse.token, let user = loginResponse.user else {
            XCTFail("Login failed")
            return
        }
        api.setAuth(token: token, user: user)
        
        // Get active desks only
        let desks = try await api.getDesks(isActive: true)
        
        // All returned desks should be active
        for desk in desks {
            XCTAssertTrue(desk.isActive, "All desks should be active")
        }
    }
    
    // MARK: - User Status Integration Tests

    func testGetUserStatus() async throws {
        // Login first
        let loginResponse = try await api.login(username: "admin", password: "your-password")
        guard loginResponse.success, let token = loginResponse.token, let user = loginResponse.user else {
            XCTFail("Login failed")
            return
        }
        api.setAuth(token: token, user: user)

        // Get status
        let status = try await api.getStatus()

        XCTAssertTrue(status.success, "Status request should succeed")
        XCTAssertNotNil(status.checkedIn, "Should have checked_in field")

        // If checked in, desk_name MUST be present for user-friendly display
        if status.checkedIn == true {
            XCTAssertNotNil(status.deskId, "desk_id should be present")
            XCTAssertNotNil(status.deskName, "desk_name MUST be present for user-friendly display - UUIDs should never be shown to users!")
            XCTAssertFalse(status.deskName?.isEmpty ?? true, "desk_name should not be empty")
            // Verify it's not a UUID (desk names should be readable)
            let isUUID = status.deskName?.contains("-") ?? false && (status.deskName?.count ?? 0) > 20
            XCTAssertFalse(isUUID, "desk_name should be a readable name, not a UUID. Got: \(status.deskName ?? "nil")")
        }
    }

    func testGetUserStatusIncludesDeskNameWhenCheckedIn() async throws {
        // Login first
        let loginResponse = try await api.login(username: "admin", password: "your-password")
        guard loginResponse.success, let token = loginResponse.token, let user = loginResponse.user else {
            XCTFail("Login failed")
            return
        }
        api.setAuth(token: token, user: user)

        // Get a desk to check into
        let desks = try await api.getDesks(isActive: true)
        guard let desk = desks.first else {
            XCTFail("No desks available")
            return
        }

        // Check current status first
        let initialStatus = try await api.getStatus()

        // If already checked in, check out first
        if initialStatus.checkedIn == true {
            _ = try await api.checkOut()
        }

        // Check in
        let checkInResponse = try await api.checkIn(deskId: desk.id)
        XCTAssertTrue(checkInResponse.success, "Check-in should succeed")

        // Get status and verify desk_name is present
        let checkedInStatus = try await api.getStatus()
        XCTAssertTrue(checkedInStatus.checkedIn ?? false, "Should be checked in")

        // CRITICAL: desk_name must be present for user-friendly UI
        XCTAssertNotNil(checkedInStatus.deskName, "desk_name is required for user-friendly display")
        XCTAssertEqual(checkedInStatus.deskName, desk.name, "desk_name should match the desk that was checked into")

        // Clean up
        _ = try await api.checkOut()
    }
    
    // MARK: - Check-In Integration Tests
    
    func testCheckInAndCheckOut() async throws {
        // Login first
        let loginResponse = try await api.login(username: "admin", password: "your-password")
        guard loginResponse.success, let token = loginResponse.token, let user = loginResponse.user else {
            XCTFail("Login failed")
            return
        }
        api.setAuth(token: token, user: user)
        
        // Get a desk to check into
        let desks = try await api.getDesks(isActive: true)
        guard let desk = desks.first else {
            XCTFail("No desks available")
            return
        }
        
        // Check current status first
        let initialStatus = try await api.getStatus()
        
        // If already checked in, check out first
        if initialStatus.checkedIn == true {
            _ = try await api.checkOut()
        }
        
        // Check in
        let checkInResponse = try await api.checkIn(deskId: desk.id)
        XCTAssertTrue(checkInResponse.success, "Check-in should succeed: \(checkInResponse.error ?? "no error")")
        XCTAssertNotNil(checkInResponse.checkInId)
        
        // Verify status
        let checkedInStatus = try await api.getStatus()
        XCTAssertTrue(checkedInStatus.checkedIn ?? false, "Should be checked in")
        XCTAssertEqual(checkedInStatus.deskId, desk.id)
        
        // Check out
        let checkOutResponse = try await api.checkOut()
        XCTAssertTrue(checkOutResponse.success, "Check-out should succeed")
        
        // Verify status again
        let finalStatus = try await api.getStatus()
        XCTAssertFalse(finalStatus.checkedIn ?? true, "Should not be checked in")
    }
    
    // MARK: - Users Integration Tests
    
    func testGetUsers() async throws {
        // Login as admin
        let loginResponse = try await api.login(username: "admin", password: "your-password")
        guard loginResponse.success, let token = loginResponse.token, let user = loginResponse.user else {
            XCTFail("Login failed")
            return
        }
        api.setAuth(token: token, user: user)
        
        // Get users
        let users = try await api.getUsers()
        
        XCTAssertFalse(users.isEmpty, "Should have at least one user")
        
        // Should include the admin user
        let adminUser = users.first { $0.username == "admin" }
        XCTAssertNotNil(adminUser, "Admin user should exist")
        XCTAssertEqual(adminUser?.role, .admin)
    }
    
    // MARK: - History Integration Tests
    
    func testGetCheckInHistory() async throws {
        // Login first
        let loginResponse = try await api.login(username: "admin", password: "your-password")
        guard loginResponse.success, let token = loginResponse.token, let user = loginResponse.user else {
            XCTFail("Login failed")
            return
        }
        api.setAuth(token: token, user: user)
        
        // Get history (may be empty if no previous check-ins)
        let history = try await api.getCheckInHistory()
        
        // Just verify we can fetch without error
        XCTAssertNotNil(history)
    }
    
    // MARK: - Audit Logs Integration Tests
    
    func testGetAuditLogs() async throws {
        // Login as admin
        let loginResponse = try await api.login(username: "admin", password: "your-password")
        guard loginResponse.success, let token = loginResponse.token, let user = loginResponse.user else {
            XCTFail("Login failed")
            return
        }
        api.setAuth(token: token, user: user)
        
        // Get audit logs
        let logs = try await api.getAuditLogs(limit: 10)
        
        // Just verify we can fetch without error
        XCTAssertNotNil(logs)
    }
    
    // MARK: - Active Check-Ins Integration Tests
    
    func testGetActiveCheckIns() async throws {
        // Login as admin
        let loginResponse = try await api.login(username: "admin", password: "your-password")
        guard loginResponse.success, let token = loginResponse.token, let user = loginResponse.user else {
            XCTFail("Login failed")
            return
        }
        api.setAuth(token: token, user: user)
        
        // Get active check-ins
        let activeCheckIns = try await api.getActiveCheckIns()
        
        // Just verify we can fetch without error
        XCTAssertNotNil(activeCheckIns)
    }
    
    // MARK: - Server Connection Integration Tests
    
    func testConnectionWithValidServer() async {
        // Test connection to the default server (localhost:3001)
        let result = await api.testConnection()
        
        XCTAssertTrue(result.success, "Should connect to server: \(result.message)")
        XCTAssertTrue(result.message.contains("Connected"), "Should have success message")
    }
    
    func testConnectionWithInvalidServer() async {
        // Save original URL
        let originalURL = api.baseURL
        
        // Set an invalid server
        api.baseURL = "http://localhost:9999"
        
        let result = await api.testConnection()
        
        XCTAssertFalse(result.success, "Should fail to connect to invalid server")
        XCTAssertFalse(result.message.isEmpty, "Should have error message")
        
        // Restore original URL
        api.baseURL = originalURL
    }
    
    func testConnectionWithInvalidURL() async {
        // Save original URL
        let originalURL = api.baseURL
        
        // Set an invalid URL (missing protocol)
        api.baseURL = "not a valid url"
        
        let result = await api.testConnection()
        
        XCTAssertFalse(result.success, "Should fail with invalid URL")
        // Error message varies - could be "Invalid server URL" or "Connection failed: unsupported URL"
        XCTAssertTrue(result.message.contains("URL") || result.message.contains("Invalid"), 
                      "Should have URL-related error message, got: \(result.message)")
        
        // Restore original URL
        api.baseURL = originalURL
    }

    // MARK: - View Field Validation Tests (prevent UUID leakage)

    func testActiveCheckInsIncludeDeskName() async throws {
        // Login as admin
        let loginResponse = try await api.login(username: "admin", password: "your-password")
        guard loginResponse.success, let token = loginResponse.token, let user = loginResponse.user else {
            XCTFail("Login failed")
            return
        }
        api.setAuth(token: token, user: user)

        // Get active check-ins
        let activeCheckIns = try await api.getActiveCheckIns()

        // If there are active check-ins, validate they have name fields
        for checkIn in activeCheckIns {
            // CRITICAL: Must have username, not just user_id (UUID)
            XCTAssertFalse(checkIn.username?.isEmpty ?? true,
                          "v_active_check_ins must return 'username' - UUIDs should never be shown to users!")
            XCTAssertNotNil(checkIn.username, "username field must be present")

            // CRITICAL: Must have desk_name, not just desk_id (UUID)
            XCTAssertFalse(checkIn.deskName?.isEmpty ?? true,
                          "v_active_check_ins must return 'desk_name' - UUIDs should never be shown to users!")
            XCTAssertNotNil(checkIn.deskName, "desk_name field must be present")

            // Verify it's not a UUID
            if let deskName = checkIn.deskName {
                let isUUID = deskName.contains("-") && deskName.count > 20
                XCTAssertFalse(isUUID, "desk_name should be readable, not a UUID. Got: \(deskName)")
            }
        }
    }

    func testCheckInHistoryIncludesDeskName() async throws {
        // Login as admin
        let loginResponse = try await api.login(username: "admin", password: "your-password")
        guard loginResponse.success, let token = loginResponse.token, let user = loginResponse.user else {
            XCTFail("Login failed")
            return
        }
        api.setAuth(token: token, user: user)

        // Get history
        let history = try await api.getCheckInHistory()

        // If there are history records, validate they have name fields
        for checkIn in history {
            // CRITICAL: Must have username
            XCTAssertFalse(checkIn.username?.isEmpty ?? true,
                          "v_check_in_history must return 'username' - UUIDs should never be shown to users!")
            XCTAssertNotNil(checkIn.username, "username field must be present")

            // CRITICAL: Must have desk_name
            XCTAssertFalse(checkIn.deskName?.isEmpty ?? true,
                          "v_check_in_history must return 'desk_name' - UUIDs should never be shown to users!")
            XCTAssertNotNil(checkIn.deskName, "desk_name field must be present")

            // Verify it's not a UUID
            if let deskName = checkIn.deskName {
                let isUUID = deskName.contains("-") && deskName.count > 20
                XCTAssertFalse(isUUID, "desk_name should be readable, not a UUID. Got: \(deskName)")
            }
        }
    }
    
    // MARK: - Zone CRUD Integration Tests
    
    func testGetZones() async throws {
        // Login as admin
        let loginResponse = try await api.login(username: "admin", password: "your-password")
        guard loginResponse.success, let token = loginResponse.token, let user = loginResponse.user else {
            XCTFail("Login failed")
            return
        }
        api.setAuth(token: token, user: user)
        
        // Get zones
        let zones = try await api.getZones()
        
        // Just verify we can fetch without error
        XCTAssertNotNil(zones)
    }
    
    func testCreateUpdateDeleteZone() async throws {
        // Login as admin
        let loginResponse = try await api.login(username: "admin", password: "your-password")
        guard loginResponse.success, let token = loginResponse.token, let user = loginResponse.user else {
            XCTFail("Login failed")
            return
        }
        api.setAuth(token: token, user: user)
        
        let testName = "Test Zone-\(UUID().uuidString.prefix(8))"
        let testDescription = "Integration test zone"
        
        // Create zone
        let createdZones = try await api.createZone(name: testName, description: testDescription)
        XCTAssertEqual(createdZones.count, 1, "Should create one zone")
        let createdZone = createdZones.first!
        XCTAssertEqual(createdZone.name, testName, "Zone name should match")
        XCTAssertEqual(createdZone.description, testDescription, "Zone description should match")
        XCTAssertTrue(createdZone.isActive, "Zone should be active")
        
        // Update zone
        let updatedName = "\(testName)-Updated"
        let updatedDescription = "Updated description"
        let updatedZones = try await api.updateZone(
            id: createdZone.id,
            name: updatedName,
            description: updatedDescription,
            isActive: false
        )
        XCTAssertEqual(updatedZones.count, 1, "Should update one zone")
        let updatedZone = updatedZones.first!
        XCTAssertEqual(updatedZone.name, updatedName, "Zone name should be updated")
        XCTAssertEqual(updatedZone.description, updatedDescription, "Zone description should be updated")
        XCTAssertFalse(updatedZone.isActive, "Zone should be inactive")
        
        // Soft-delete zone
        let deletedZones = try await api.deleteZone(id: createdZone.id)
        XCTAssertEqual(deletedZones.count, 1, "Should soft-delete one zone")
        let deletedZone = deletedZones.first!
        XCTAssertNotNil(deletedZone.deletedAt, "Zone should have deletedAt timestamp")
        
        // Verify zone is excluded from getZones (soft-delete)
        let activeZones = try await api.getZones()
        let foundDeletedZone = activeZones.first { $0.id == createdZone.id }
        XCTAssertNil(foundDeletedZone, "Soft-deleted zone should not appear in active zones")
    }
    
    func testCreateUpdateDeleteDesk() async throws {
        // Login as admin
        let loginResponse = try await api.login(username: "admin", password: "your-password")
        guard loginResponse.success, let token = loginResponse.token, let user = loginResponse.user else {
            XCTFail("Login failed")
            return
        }
        api.setAuth(token: token, user: user)
        
        let testName = "Test Desk-\(UUID().uuidString.prefix(8))"
        let testZone = "Zone A"
        let testDescription = "Integration test desk"
        
        // Create desk
        let createdDesks = try await api.createDesk(name: testName, zone: testZone, description: testDescription)
        XCTAssertEqual(createdDesks.count, 1, "Should create one desk")
        let createdDesk = createdDesks.first!
        XCTAssertEqual(createdDesk.name, testName, "Desk name should match")
        XCTAssertEqual(createdDesk.zone, testZone, "Desk zone should match")
        XCTAssertEqual(createdDesk.description, testDescription, "Desk description should match")
        XCTAssertTrue(createdDesk.isActive, "Desk should be active")
        
        // Update desk
        let updatedName = "\(testName)-Updated"
        let updatedDescription = "Updated description"
        let updatedDesks = try await api.updateDesk(
            id: createdDesk.id,
            name: updatedName,
            zone: testZone,
            description: updatedDescription,
            isActive: false
        )
        XCTAssertEqual(updatedDesks.count, 1, "Should update one desk")
        let updatedDesk = updatedDesks.first!
        XCTAssertEqual(updatedDesk.name, updatedName, "Desk name should be updated")
        XCTAssertEqual(updatedDesk.description, updatedDescription, "Desk description should be updated")
        XCTAssertFalse(updatedDesk.isActive, "Desk should be inactive")
        
        // Soft-delete desk
        let deletedDesks = try await api.deleteDesk(id: createdDesk.id)
        XCTAssertEqual(deletedDesks.count, 1, "Should soft-delete one desk")
        let deletedDesk = deletedDesks.first!
        XCTAssertNotNil(deletedDesk.deletedAt, "Desk should have deletedAt timestamp")
        
        // Verify desk is excluded from getDesks (soft-delete)
        let activeDesks = try await api.getDesks()
        let foundDeletedDesk = activeDesks.first { $0.id == createdDesk.id }
        XCTAssertNil(foundDeletedDesk, "Soft-deleted desk should not appear in active desks")
    }
    
    func testCreateUpdateDeleteUser() async throws {
        // Login as admin
        let loginResponse = try await api.login(username: "admin", password: "your-password")
        guard loginResponse.success, let token = loginResponse.token, let user = loginResponse.user else {
            XCTFail("Login failed")
            return
        }
        api.setAuth(token: token, user: user)
        
        let testUsername = "testuser-\(UUID().uuidString.prefix(8))"
        let testPassword = "test-user-password"
        
        // Create user via register
        let registerResponse = try await api.createUser(username: testUsername, password: testPassword, role: .user)
        XCTAssertTrue(registerResponse.success, "User registration should succeed")
        
        let userId = registerResponse.userId
        
        // Get users and verify created user
        let users = try await api.getUsers()
        let createdUser = users.first { $0.username == testUsername }
        XCTAssertNotNil(createdUser, "Created user should appear in users list")
        if let newUser = createdUser {
            XCTAssertEqual(newUser.role, .user, "User should have user role")
            XCTAssertTrue(newUser.isActive, "User should be active")
        }
        
        // Update user
        let updatedDesks = try await api.updateUser(id: userId, username: "\(testUsername)-updated", role: nil, isActive: nil)
        XCTAssertEqual(updatedDesks.count, 1, "Should update one user")
        let updatedUser = updatedDesks.first!
        XCTAssertEqual(updatedUser.username, "\(testUsername)-updated", "Username should be updated")
        
        // Soft-delete user
        let deletedUsers = try await api.deleteUser(id: userId)
        XCTAssertEqual(deletedUsers.count, 1, "Should soft-delete one user")
        let deletedUser = deletedUsers.first!
        XCTAssertNotNil(deletedUser.deletedAt, "User should have deletedAt timestamp")
        
        // Verify user is excluded from getUsers (soft-delete)
        let activeUsers = try await api.getUsers()
        let foundDeletedUser = activeUsers.first { $0.id == userId }
        XCTAssertNil(foundDeletedUser, "Soft-deleted user should not appear in active users")
    }
}
