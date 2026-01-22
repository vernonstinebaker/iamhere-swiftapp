import XCTest
@testable import iamhere

final class ModelsTests: XCTestCase {
    
    // MARK: - User Model Tests
    
    func testUserDecoding() throws {
        let json = """
        {
            "id": "550e8400-e29b-41d4-a716-446655440000",
            "username": "testuser",
            "role": "user",
            "is_active": true,
            "last_login": "2024-01-21T10:00:00Z",
            "created_at": "2024-01-20T10:00:00Z",
            "updated_at": "2024-01-20T10:00:00Z",
            "deleted_at": null
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let user = try decoder.decode(User.self, from: json)
        
        XCTAssertEqual(user.id, "550e8400-e29b-41d4-a716-446655440000")
        XCTAssertEqual(user.username, "testuser")
        XCTAssertEqual(user.role, .user)
        XCTAssertTrue(user.isActive)
        XCTAssertNotNil(user.lastLogin)
    }
    
    func testUserRoleDecoding() throws {
        let json = """
        {
            "id": "123",
            "username": "admin",
            "role": "admin",
            "is_active": true,
            "last_login": null,
            "created_at": "2024-01-20T10:00:00Z",
            "updated_at": "2024-01-20T10:00:00Z",
            "deleted_at": null
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let user = try decoder.decode(User.self, from: json)
        
        XCTAssertEqual(user.role, .admin)
    }
    
    // MARK: - Desk Model Tests
    
    func testDeskDecoding() throws {
        let json = """
        {
            "id": "550e8400-e29b-41d4-a716-4466554400001",
            "name": "Desk-1",
            "zone": "Zone A",
            "description": "Test desk",
            "is_active": true,
            "created_at": "2024-01-20T10:00:00Z",
            "updated_at": "2024-01-20T10:00:00Z",
            "deleted_at": null
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let desk = try decoder.decode(Desk.self, from: json)
        
        XCTAssertEqual(desk.name, "Desk-1")
        XCTAssertEqual(desk.zone, "Zone A")
        XCTAssertEqual(desk.description, "Test desk")
        XCTAssertTrue(desk.isActive)
    }
    
    func testDeskWithNilDescription() throws {
        let json = """
        {
            "id": "123",
            "name": "Desk-1",
            "zone": "Zone A",
            "description": null,
            "is_active": true,
            "created_at": "2024-01-20T10:00:00Z",
            "updated_at": "2024-01-20T10:00:00Z",
            "deleted_at": null
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let desk = try decoder.decode(Desk.self, from: json)
        
        XCTAssertNil(desk.description)
    }
    
    // MARK: - CheckIn Model Tests
    
    func testCheckInDecoding() throws {
        let json = """
        {
            "id": "550e8400-e29b-41d4-a716-4466554400002",
            "user_id": "user-123",
            "desk_id": "desk-123",
            "check_in_time": "2024-01-21T09:00:00Z",
            "check_out_time": "2024-01-21T10:00:00Z",
            "duration_seconds": 3600,
            "forced_checkout": false,
            "notes": null,
            "created_at": "2024-01-21T09:00:00Z",
            "updated_at": "2024-01-21T10:00:00Z"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let checkIn = try decoder.decode(CheckIn.self, from: json)
        
        XCTAssertEqual(checkIn.durationSeconds, 3600)
        XCTAssertEqual(checkIn.wasForcedCheckout, false)
        XCTAssertNotNil(checkIn.checkOutTime)
        XCTAssertEqual(checkIn.duration, "1h 0m")
    }
    
    /// Test decoding from v_active_check_ins view format (no forced_checkout, notes, check_out_time)
    func testCheckInFromActiveCheckInsView() throws {
        let json = """
        {
            "id": "e985399c-acd4-4861-be4a-96f7daaffd7b",
            "user_id": "fb3b9b46-862d-4d25-8b4a-39475bac6231",
            "username": "admin",
            "desk_id": "1a3e8627-384b-42cd-92ef-2d363e8813ea",
            "desk_name": "Desk-1",
            "desk_zone": "Zone A",
            "check_in_time": "2026-01-21T13:00:29.909255+00:00",
            "duration_seconds": 197
        }
        """.data(using: .utf8)!
        
        let checkIn = try JSONDecoder().decode(CheckIn.self, from: json)
        
        XCTAssertEqual(checkIn.id, "e985399c-acd4-4861-be4a-96f7daaffd7b")
        XCTAssertEqual(checkIn.username, "admin")
        XCTAssertEqual(checkIn.deskName, "Desk-1")
        XCTAssertEqual(checkIn.deskZone, "Zone A")
        XCTAssertEqual(checkIn.durationSeconds, 197)
        XCTAssertNil(checkIn.checkOutTime)
        XCTAssertNil(checkIn.forcedCheckout)
        XCTAssertEqual(checkIn.wasForcedCheckout, false) // defaults to false
    }
    
    /// Test decoding from v_check_in_history view format
    func testCheckInFromHistoryView() throws {
        let json = """
        {
            "id": "5404c92a-adf6-485c-8026-612dffb21b2a",
            "user_id": "fb3b9b46-862d-4d25-8b4a-39475bac6231",
            "username": "admin",
            "desk_id": "1a3e8627-384b-42cd-92ef-2d363e8813ea",
            "desk_name": "Desk-1",
            "desk_zone": "Zone A",
            "check_in_time": "2026-01-21T10:01:25.796834+00:00",
            "check_out_time": "2026-01-21T10:01:25.83899+00:00",
            "duration_seconds": 0,
            "forced_checkout": false,
            "notes": null
        }
        """.data(using: .utf8)!
        
        let checkIn = try JSONDecoder().decode(CheckIn.self, from: json)
        
        XCTAssertEqual(checkIn.id, "5404c92a-adf6-485c-8026-612dffb21b2a")
        XCTAssertEqual(checkIn.username, "admin")
        XCTAssertEqual(checkIn.deskName, "Desk-1")
        XCTAssertNotNil(checkIn.checkOutTime)
        XCTAssertEqual(checkIn.wasForcedCheckout, false)
        XCTAssertNil(checkIn.createdAt) // not in view
        XCTAssertNil(checkIn.updatedAt) // not in view
    }
    
    /// Test decoding array of active check-ins (simulating real API response)
    func testActiveCheckInsArrayDecoding() throws {
        let json = """
        [
            {
                "id": "e985399c-acd4-4861-be4a-96f7daaffd7b",
                "user_id": "fb3b9b46-862d-4d25-8b4a-39475bac6231",
                "username": "admin",
                "desk_id": "1a3e8627-384b-42cd-92ef-2d363e8813ea",
                "desk_name": "Desk-1",
                "desk_zone": "Zone A",
                "check_in_time": "2026-01-21T13:00:29.909255+00:00",
                "duration_seconds": 197
            },
            {
                "id": "c5f02994-845d-4d7e-a1c7-8c84a786f403",
                "user_id": "42bfb4f3-941a-41fb-975c-d408e02cff94",
                "username": "vds",
                "desk_id": "1a3e8627-384b-42cd-92ef-2d363e8813ea",
                "desk_name": "Desk-1",
                "desk_zone": "Zone A",
                "check_in_time": "2026-01-21T13:02:16.11076+00:00",
                "duration_seconds": 91
            }
        ]
        """.data(using: .utf8)!
        
        let checkIns = try JSONDecoder().decode([CheckIn].self, from: json)
        
        XCTAssertEqual(checkIns.count, 2)
        XCTAssertEqual(checkIns[0].username, "admin")
        XCTAssertEqual(checkIns[1].username, "vds")
    }
    
    func testCheckInDurationFormatting() throws {
        // 1 minute
        let json1 = """
        {
            "id": "1", "user_id": "user-1", "desk_id": "desk-1",
            "check_in_time": "2024-01-21T09:00:00Z", "check_out_time": "2024-01-21T09:01:00Z",
            "duration_seconds": 60, "forced_checkout": false, "notes": null,
            "created_at": "2024-01-21T09:00:00Z", "updated_at": "2024-01-21T09:01:00Z"
        }
        """.data(using: .utf8)!
        let checkIn1 = try JSONDecoder().decode(CheckIn.self, from: json1)
        XCTAssertEqual(checkIn1.duration, "1m")
        
        // 1 hour 1 minute
        let json2 = """
        {
            "id": "2", "user_id": "user-2", "desk_id": "desk-2",
            "check_in_time": "2024-01-21T09:00:00Z", "check_out_time": "2024-01-21T10:01:05Z",
            "duration_seconds": 3665, "forced_checkout": false, "notes": null,
            "created_at": "2024-01-21T09:00:00Z", "updated_at": "2024-01-21T10:01:05Z"
        }
        """.data(using: .utf8)!
        let checkIn2 = try JSONDecoder().decode(CheckIn.self, from: json2)
        XCTAssertEqual(checkIn2.duration, "1h 1m")
        
        // nil duration
        let json3 = """
        {
            "id": "3", "user_id": "user-3", "desk_id": "desk-3",
            "check_in_time": "2024-01-21T09:00:00Z", "check_out_time": null,
            "duration_seconds": null, "forced_checkout": false, "notes": null,
            "created_at": "2024-01-21T09:00:00Z", "updated_at": "2024-01-21T09:00:00Z"
        }
        """.data(using: .utf8)!
        let checkIn3 = try JSONDecoder().decode(CheckIn.self, from: json3)
        XCTAssertEqual(checkIn3.duration, "-")
    }
    
    // MARK: - AuditLog Model Tests
    
    func testAuditLogDecoding() throws {
        let json = """
        {
            "id": "550e8400-e29b-41d4-a716-4466554400003",
            "admin_user_id": "admin-123",
            "admin_username": "admin",
            "action_type": "create",
            "entity_type": "user",
            "entity_id": "user-456",
            "details": {"username": "testuser", "action": "created"},
            "ip_address": "192.168.1.1",
            "user_agent": "iamhere/1.0",
            "created_at": "2024-01-21T10:00:00Z"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let auditLog = try decoder.decode(AuditLog.self, from: json)
        
        XCTAssertEqual(auditLog.actionType, "create")
        XCTAssertEqual(auditLog.entityType, "user")
        XCTAssertEqual(auditLog.entityId, "user-456")
        XCTAssertEqual(auditLog.adminUsername, "admin")
        XCTAssertNotNil(auditLog.details)
        XCTAssertNotNil(auditLog.detailsString)
        XCTAssertEqual(auditLog.ipAddress, "192.168.1.1")
    }
    
    func testAuditLogWithNullDetails() throws {
        let json = """
        {
            "id": "550e8400-e29b-41d4-a716-4466554400004",
            "admin_user_id": "admin-123",
            "admin_username": null,
            "action_type": "delete",
            "entity_type": "desk",
            "entity_id": "desk-456",
            "details": null,
            "ip_address": null,
            "user_agent": null,
            "created_at": "2024-01-21T10:00:00Z"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let auditLog = try decoder.decode(AuditLog.self, from: json)
        
        XCTAssertEqual(auditLog.actionType, "delete")
        XCTAssertNil(auditLog.adminUsername)
        XCTAssertNil(auditLog.details)
        XCTAssertNil(auditLog.detailsString)
    }
    
    /// Test decoding array of audit logs (simulating real API response)
    func testAuditLogArrayDecoding() throws {
        let json = """
        [
            {
                "id": "52eb24f9-0de7-4188-a9d8-b810853ea1ff",
                "admin_user_id": "fb3b9b46-862d-4d25-8b4a-39475bac6231",
                "admin_username": "admin",
                "action_type": "login",
                "entity_type": "user",
                "entity_id": "fb3b9b46-862d-4d25-8b4a-39475bac6231",
                "details": {"username": "admin"},
                "ip_address": null,
                "user_agent": null,
                "created_at": "2026-01-21T07:25:40.414243+00:00"
            },
            {
                "id": "4351f2e5-e5d8-47b8-9124-3e61fdf64f69",
                "admin_user_id": "fb3b9b46-862d-4d25-8b4a-39475bac6231",
                "admin_username": "admin",
                "action_type": "login",
                "entity_type": "user",
                "entity_id": "fb3b9b46-862d-4d25-8b4a-39475bac6231",
                "details": {"username": "admin"},
                "ip_address": null,
                "user_agent": null,
                "created_at": "2026-01-21T08:36:16.520526+00:00"
            }
        ]
        """.data(using: .utf8)!
        
        let logs = try JSONDecoder().decode([AuditLog].self, from: json)
        
        XCTAssertEqual(logs.count, 2)
        XCTAssertEqual(logs[0].actionType, "login")
        XCTAssertEqual(logs[0].adminUsername, "admin")
        XCTAssertEqual(logs[1].actionType, "login")
        XCTAssertNotNil(logs[0].details)
    }
    
    // MARK: - LoginResponse Model Tests
    
    func testLoginResponseDecoding() throws {
        let json = """
        {
            "success": true,
            "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.test",
            "user": {
                "id": "user-123",
                "username": "test",
                "role": "user"
            },
            "expires_at": "2024-01-22T10:00:00Z"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let response = try decoder.decode(LoginResponse.self, from: json)
        
        XCTAssertTrue(response.success)
        XCTAssertEqual(response.token, "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.test")
        XCTAssertEqual(response.user?.username, "test")
        XCTAssertEqual(response.user?.role, .user)
    }
    
    func testLoginResponseWithFailure() throws {
        let json = """
        {
            "success": false,
            "error": "Invalid credentials"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let response = try decoder.decode(LoginResponse.self, from: json)
        
        XCTAssertFalse(response.success)
        XCTAssertNil(response.token)
        XCTAssertNil(response.user)
        XCTAssertEqual(response.error, "Invalid credentials")
    }
    
    // MARK: - CheckInResponse Model Tests
    
    func testCheckInResponseDecoding() throws {
        let json = """
        {
            "success": true,
            "check_in_id": "checkin-123",
            "desk_id": "desk-123",
            "desk_name": "Desk-1",
            "check_in_time": "2024-01-21T10:00:00Z",
            "error": null,
            "conflict": false,
            "message": null
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let response = try decoder.decode(CheckInResponse.self, from: json)
        
        XCTAssertTrue(response.success)
        XCTAssertEqual(response.checkInId, "checkin-123")
        XCTAssertEqual(response.deskName, "Desk-1")
        XCTAssertFalse(response.conflict ?? false)
    }
    
    func testCheckInResponseWithConflict() throws {
        let json = """
        {
            "success": false,
            "error": "Already checked in",
            "conflict": true,
            "current_desk_id": "desk-1",
            "requested_desk_id": "desk-2",
            "check_in_time": "2024-01-21T09:00:00Z",
            "message": "Already checked in to a different desk"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let response = try decoder.decode(CheckInResponse.self, from: json)
        
        XCTAssertFalse(response.success)
        XCTAssertTrue(response.conflict ?? false)
        XCTAssertEqual(response.currentDeskId, "desk-1")
        XCTAssertEqual(response.requestedDeskId, "desk-2")
    }
    
    /// Test decoding CheckInResponse when desk is occupied by another user (EU-009)
    func testCheckInResponseWithOccupiedDesk() throws {
        let json = """
        {
            "success": false,
            "error": "Desk is currently occupied",
            "occupied": true,
            "occupied_by": "user1",
            "occupied_since": "2024-01-21T08:00:00Z"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let response = try decoder.decode(CheckInResponse.self, from: json)
        
        XCTAssertFalse(response.success)
        XCTAssertTrue(response.isDeskOccupied)
        XCTAssertEqual(response.occupied, true)
        XCTAssertEqual(response.occupiedBy, "user1")
        XCTAssertEqual(response.occupiedSince, "2024-01-21T08:00:00Z")
        XCTAssertEqual(response.error, "Desk is currently occupied")
    }
    
    /// Test isDeskOccupied computed property returns false when not occupied
    func testCheckInResponseIsDeskOccupiedFalseWhenNil() throws {
        let json = """
        {
            "success": true,
            "check_in_id": "checkin-123",
            "desk_id": "desk-123",
            "desk_name": "Desk-1",
            "check_in_time": "2024-01-21T10:00:00Z"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let response = try decoder.decode(CheckInResponse.self, from: json)
        
        XCTAssertTrue(response.success)
        XCTAssertFalse(response.isDeskOccupied)
        XCTAssertNil(response.occupied)
        XCTAssertNil(response.occupiedBy)
        XCTAssertNil(response.occupiedSince)
    }
    
    // MARK: - UserStatusResponse Model Tests
    
    func testUserStatusResponseDecoding() throws {
        let json = """
        {
            "success": true,
            "checked_in": true,
            "check_in_id": "checkin-123",
            "desk_id": "desk-123",
            "check_in_time": "2024-01-21T09:00:00Z",
            "duration_seconds": 1800
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let response = try decoder.decode(UserStatusResponse.self, from: json)
        
        XCTAssertTrue(response.success)
        XCTAssertTrue(response.checkedIn ?? false)
        XCTAssertEqual(response.durationSeconds, 1800)
    }
    
    // MARK: - RegisterUserResponse Model Tests
    
    func testRegisterUserResponseDecoding() throws {
        let json = """
        {
            "role": "user",
            "success": true,
            "user_id": "90d2bc11-3ef9-4d40-a475-50b30ce1b61d",
            "username": "testuser123"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let response = try decoder.decode(RegisterUserResponse.self, from: json)
        
        XCTAssertTrue(response.success)
        XCTAssertEqual(response.userId, "90d2bc11-3ef9-4d40-a475-50b30ce1b61d")
        XCTAssertEqual(response.username, "testuser123")
        XCTAssertEqual(response.role, "user")
    }
    
    func testRegisterUserResponseWithAdminRole() throws {
        let json = """
        {
            "role": "admin",
            "success": true,
            "user_id": "abc123-def456",
            "username": "newadmin"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let response = try decoder.decode(RegisterUserResponse.self, from: json)
        
        XCTAssertTrue(response.success)
        XCTAssertEqual(response.role, "admin")
        XCTAssertEqual(response.username, "newadmin")
    }
    
    // MARK: - UserRole Enum Tests
    
    func testUserRoleEnum() {
        XCTAssertEqual(UserRole.user.rawValue, "user")
        XCTAssertEqual(UserRole.admin.rawValue, "admin")
        
        XCTAssertEqual(UserRole.allCases.count, 2)
    }
    
    // MARK: - Date Extension Tests
    
    func testDateFromISO8601String() {
        let dateString = "2024-01-21T10:00:00Z"
        let date = Date(iso8601String: dateString)
        
        XCTAssertNotNil(date)
    }
    
    func testDateFromISO8601StringWithFractionalSeconds() {
        let dateString = "2024-01-21T10:00:00.123Z"
        let date = Date(iso8601String: dateString)
        
        XCTAssertNotNil(date)
    }
    
    func testDateFromInvalidString() {
        let dateString = "not-a-date"
        let date = Date(iso8601String: dateString)
        
        XCTAssertNil(date)
    }
    
    func testDateToISO8601String() {
        let date = Date()
        let string = date.iso8601String
        
        XCTAssertFalse(string.isEmpty)
        XCTAssertTrue(string.contains("T"))
    }
    
    // MARK: - Audit Log Check-In/Check-Out Tests
    
    /// Test decoding audit log for check-in action
    func testAuditLogCheckInDecoding() throws {
        let json = """
        {
            "id": "audit-123",
            "admin_user_id": "user-123",
            "admin_username": "testuser",
            "action_type": "create",
            "entity_type": "check_in",
            "entity_id": "checkin-123",
            "details": {
                "username": "testuser",
                "desk_name": "Desk-1",
                "desk_zone": "Zone A"
            },
            "ip_address": null,
            "user_agent": null,
            "created_at": "2024-01-21T10:00:00Z"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let auditLog = try decoder.decode(AuditLog.self, from: json)
        
        XCTAssertEqual(auditLog.actionType, "create")
        XCTAssertEqual(auditLog.entityType, "check_in")
        XCTAssertNotNil(auditLog.details)
        
        // Verify check-in details (AnyCodable wraps values in .value)
        if let details = auditLog.details,
           let username = details["username"]?.value as? String,
           let deskName = details["desk_name"]?.value as? String,
           let deskZone = details["desk_zone"]?.value as? String {
            XCTAssertEqual(username, "testuser")
            XCTAssertEqual(deskName, "Desk-1")
            XCTAssertEqual(deskZone, "Zone A")
        } else {
            XCTFail("Check-in audit log should contain username, desk_name, and desk_zone")
        }
    }
    
    /// Test decoding audit log for normal check-out action
    func testAuditLogCheckOutDecoding() throws {
        let json = """
        {
            "id": "audit-456",
            "admin_user_id": "user-123",
            "admin_username": "testuser",
            "action_type": "update",
            "entity_type": "check_in",
            "entity_id": "checkin-123",
            "details": {
                "username": "testuser",
                "desk_name": "Desk-1",
                "desk_zone": "Zone A",
                "duration_seconds": 3600,
                "forced": false,
                "admin_username": null
            },
            "ip_address": null,
            "user_agent": null,
            "created_at": "2024-01-21T11:00:00Z"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let auditLog = try decoder.decode(AuditLog.self, from: json)
        
        XCTAssertEqual(auditLog.actionType, "update")
        XCTAssertEqual(auditLog.entityType, "check_in")
        XCTAssertNotNil(auditLog.details)
        
        // Verify check-out details (AnyCodable wraps values in .value)
        if let details = auditLog.details,
           let durationSeconds = details["duration_seconds"]?.value as? Int,
           let forced = details["forced"]?.value as? Bool {
            XCTAssertEqual(durationSeconds, 3600)
            XCTAssertFalse(forced, "Normal checkout should not be forced")
        } else {
            XCTFail("Check-out audit log should contain duration_seconds and forced flag")
        }
    }
    
    /// Test decoding audit log for forced check-out action
    func testAuditLogForcedCheckOutDecoding() throws {
        let json = """
        {
            "id": "audit-789",
            "admin_user_id": "admin-123",
            "admin_username": "admin",
            "action_type": "update",
            "entity_type": "check_in",
            "entity_id": "checkin-123",
            "details": {
                "username": "testuser",
                "desk_name": "Desk-1",
                "desk_zone": "Zone A",
                "duration_seconds": 1800,
                "forced": true,
                "admin_username": "admin"
            },
            "ip_address": null,
            "user_agent": null,
            "created_at": "2024-01-21T11:30:00Z"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let auditLog = try decoder.decode(AuditLog.self, from: json)
        
        XCTAssertEqual(auditLog.actionType, "update")
        XCTAssertEqual(auditLog.entityType, "check_in")
        XCTAssertNotNil(auditLog.details)
        
        // Verify forced checkout details (AnyCodable wraps values in .value)
        if let details = auditLog.details,
           let forced = details["forced"]?.value as? Bool,
           let adminUsername = details["admin_username"]?.value as? String {
            XCTAssertTrue(forced, "Forced checkout should have forced=true")
            XCTAssertEqual(adminUsername, "admin", "Forced checkout should include admin username")
        } else {
            XCTFail("Forced check-out audit log should contain forced=true and admin_username")
        }
    }
    
    // MARK: - Audit Log Zone Tests
    
    /// Test decoding audit log for zone create action
    func testAuditLogZoneCreateDecoding() throws {
        let json = """
        {
            "id": "audit-zone-1",
            "admin_user_id": "admin-123",
            "admin_username": "admin",
            "action_type": "create",
            "entity_type": "zone",
            "entity_id": "zone-123",
            "details": {
                "name": "Zone A",
                "description": "First floor zone"
            },
            "ip_address": null,
            "user_agent": null,
            "created_at": "2024-01-21T10:00:00Z"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let auditLog = try decoder.decode(AuditLog.self, from: json)
        
        XCTAssertEqual(auditLog.actionType, "create")
        XCTAssertEqual(auditLog.entityType, "zone")
        XCTAssertNotNil(auditLog.details)
        
        // Verify zone create details (AnyCodable wraps values in .value)
        if let details = auditLog.details,
           let name = details["name"]?.value as? String {
            XCTAssertEqual(name, "Zone A")
        } else {
            XCTFail("Zone create audit log should contain name")
        }
    }
    
    /// Test decoding audit log for zone update action with changes
    func testAuditLogZoneUpdateDecoding() throws {
        let json = """
        {
            "id": "audit-zone-2",
            "admin_user_id": "admin-123",
            "admin_username": "admin",
            "action_type": "update",
            "entity_type": "zone",
            "entity_id": "zone-123",
            "details": {
                "name": "Zone A",
                "changes": [
                    {"field": "description", "old": "First floor", "new": "Ground floor"}
                ]
            },
            "ip_address": null,
            "user_agent": null,
            "created_at": "2024-01-21T11:00:00Z"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let auditLog = try decoder.decode(AuditLog.self, from: json)
        
        XCTAssertEqual(auditLog.actionType, "update")
        XCTAssertEqual(auditLog.entityType, "zone")
        XCTAssertNotNil(auditLog.details)
        
        // Verify zone update details with changes (AnyCodable wraps values in .value)
        if let details = auditLog.details,
           let changesValue = details["changes"]?.value as? [Any?],
           let firstChange = changesValue.first as? [String: Any?] {
            XCTAssertEqual(firstChange["field"] as? String, "description")
            XCTAssertEqual(firstChange["old"] as? String, "First floor")
            XCTAssertEqual(firstChange["new"] as? String, "Ground floor")
        } else {
            XCTFail("Zone update audit log should contain changes array")
        }
    }
    
    /// Test decoding audit log for zone delete action (soft delete)
    func testAuditLogZoneDeleteDecoding() throws {
        let json = """
        {
            "id": "audit-zone-3",
            "admin_user_id": "admin-123",
            "admin_username": "admin",
            "action_type": "delete",
            "entity_type": "zone",
            "entity_id": "zone-123",
            "details": {
                "name": "Zone A",
                "soft_delete": true
            },
            "ip_address": null,
            "user_agent": null,
            "created_at": "2024-01-21T12:00:00Z"
        }
        """.data(using: .utf8)!
        
        let decoder = JSONDecoder()
        let auditLog = try decoder.decode(AuditLog.self, from: json)
        
        XCTAssertEqual(auditLog.actionType, "delete")
        XCTAssertEqual(auditLog.entityType, "zone")
        XCTAssertNotNil(auditLog.details)
        
        // Verify zone delete details (AnyCodable wraps values in .value)
        if let details = auditLog.details,
           let softDelete = details["soft_delete"]?.value as? Bool {
            XCTAssertTrue(softDelete, "Zone delete should be soft delete")
        } else {
            XCTFail("Zone delete audit log should contain soft_delete flag")
        }
    }
    
    /// Test that all entity types are supported
    func testAuditLogEntityTypesSupported() throws {
        let entityTypes = ["user", "desk", "check_in", "zone"]
        
        for entityType in entityTypes {
            let json = """
            {
                "id": "audit-\(entityType)",
                "admin_user_id": "admin-123",
                "admin_username": "admin",
                "action_type": "create",
                "entity_type": "\(entityType)",
                "entity_id": "\(entityType)-123",
                "details": {},
                "ip_address": null,
                "user_agent": null,
                "created_at": "2024-01-21T10:00:00Z"
            }
            """.data(using: .utf8)!
            
            let auditLog = try JSONDecoder().decode(AuditLog.self, from: json)
            XCTAssertEqual(auditLog.entityType, entityType, "Should support entity_type '\(entityType)'")
        }
    }
}
