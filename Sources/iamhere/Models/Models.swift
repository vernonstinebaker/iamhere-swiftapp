import Foundation
import SwiftUI

// MARK: - Date Formatting Utilities

/// Shared ISO8601 date formatter instance
let iso8601Formatter: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return formatter
}()

/// Alternative formatter without fractional seconds for compatibility
let iso8601FormatterNoFraction: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter
}()

extension Date {
    /// Initialize a Date from an ISO8601 string
    init?(iso8601String: String) {
        if let date = iso8601Formatter.date(from: iso8601String) {
            self = date
        } else if let date = iso8601FormatterNoFraction.date(from: iso8601String) {
            self = date
        } else {
            return nil
        }
    }
    
    /// Convert Date to ISO8601 string
    var iso8601String: String {
        iso8601Formatter.string(from: self)
    }
}

// MARK: - Enums

public enum UserRole: String, Codable, CaseIterable {
    case user = "user"
    case admin = "admin"
}

// MARK: - User Models

public struct User: Codable, Identifiable {
    public let id: String
    public let username: String
    public let role: UserRole
    public let isActive: Bool
    public let lastLogin: String?
    public let createdAt: String
    public let updatedAt: String
    public let deletedAt: String?
    
    enum CodingKeys: String, CodingKey {
        case id, username, role
        case isActive = "is_active"
        case lastLogin = "last_login"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case deletedAt = "deleted_at"
    }
}

public struct LoginUser: Codable {
    public let id: String
    public let username: String
    public let role: UserRole
}

// MARK: - Desk Models

public struct Desk: Codable, Identifiable, Equatable {
    public let id: String
    public let name: String
    public let zone: String
    public let description: String?
    public let isActive: Bool
    public let createdAt: String
    public let updatedAt: String
    public let deletedAt: String?
    
    enum CodingKeys: String, CodingKey {
        case id, name, zone, description
        case isActive = "is_active"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case deletedAt = "deleted_at"
    }
    

}

// MARK: - Zone Models

public struct Zone: Codable, Identifiable, Equatable {
    public let id: String
    public let name: String
    public let description: String?
    public let isActive: Bool
    public let createdAt: String
    public let updatedAt: String
    public let deletedAt: String?
    
    enum CodingKeys: String, CodingKey {
        case id, name, description
        case isActive = "is_active"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case deletedAt = "deleted_at"
    }
}

// MARK: - Check-In Models

public struct CheckIn: Codable, Identifiable {
    public let id: String
    public let userId: String
    public let deskId: String
    public let checkInTime: String
    public let checkOutTime: String?
    public let durationSeconds: Int?
    public let forcedCheckout: Bool?  // Optional - not present in v_active_check_ins
    public let notes: String?
    
    // These fields are present in check_ins table but not in views
    public let createdAt: String?
    public let updatedAt: String?
    
    // Additional fields from views (v_check_in_history, v_active_check_ins)
    public var username: String?
    public var deskName: String?
    public var deskZone: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case deskId = "desk_id"
        case checkInTime = "check_in_time"
        case checkOutTime = "check_out_time"
        case durationSeconds = "duration_seconds"
        case forcedCheckout = "forced_checkout"
        case notes
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case username
        case deskName = "desk_name"
        case deskZone = "desk_zone"
    }
    
    /// Whether this was a forced checkout (defaults to false if not present)
    public var wasForcedCheckout: Bool {
        forcedCheckout ?? false
    }
    
    var duration: String {
        guard let seconds = durationSeconds else { return "-" }
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }
    
    var formattedCheckInTime: String {
        formatDateTime(checkInTime)
    }
    
    var formattedCheckOutTime: String {
        guard let outTime = checkOutTime else { return "Still checked in" }
        return formatDateTime(outTime)
    }
    
    private func formatDateTime(_ dateString: String) -> String {
        guard let date = Date(iso8601String: dateString) else { return dateString }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Audit Log Models

public struct AuditLog: Codable, Identifiable {
    public let id: String
    public let adminUserId: String?
    public let adminUsername: String?
    public let actionType: String
    public let entityType: String
    public let entityId: String?
    public let details: [String: AnyCodable]?
    public let ipAddress: String?
    public let userAgent: String?
    public let createdAt: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case adminUserId = "admin_user_id"
        case adminUsername = "admin_username"
        case actionType = "action_type"
        case entityType = "entity_type"
        case entityId = "entity_id"
        case details
        case ipAddress = "ip_address"
        case userAgent = "user_agent"
        case createdAt = "created_at"
    }
    
    /// Helper to get details as a string representation
    public var detailsString: String? {
        guard let details = details else { return nil }
        let pairs = details.map { "\($0.key): \($0.value.value ?? "nil")" }
        return pairs.joined(separator: ", ")
    }
}

/// A type-erased Codable wrapper for JSON values
public struct AnyCodable: Codable {
    public let value: Any?
    
    public init(_ value: Any?) {
        self.value = value
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        if container.decodeNil() {
            self.value = nil
        } else if let bool = try? container.decode(Bool.self) {
            self.value = bool
        } else if let int = try? container.decode(Int.self) {
            self.value = int
        } else if let double = try? container.decode(Double.self) {
            self.value = double
        } else if let string = try? container.decode(String.self) {
            self.value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            self.value = array.map { $0.value }
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            self.value = dict.mapValues { $0.value }
        } else {
            self.value = nil
        }
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        
        switch value {
        case nil:
            try container.encodeNil()
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let array as [Any?]:
            try container.encode(array.map { AnyCodable($0) })
        case let dict as [String: Any?]:
            try container.encode(dict.mapValues { AnyCodable($0) })
        default:
            try container.encodeNil()
        }
    }
}

// MARK: - API Response Models

public struct LoginResponse: Codable {
    public let success: Bool
    public let token: String?
    public let user: LoginUser?
    public let expiresAt: String?
    public let error: String?
    
    enum CodingKeys: String, CodingKey {
        case success, token, user, error
        case expiresAt = "expires_at"
    }
}

public struct CheckInResponse: Codable {
    public let success: Bool
    public let checkInId: String?
    public let deskId: String?
    public let deskName: String?
    public let checkInTime: String?
    public let error: String?
    public let conflict: Bool?
    public let message: String?
    public let currentDeskId: String?
    public let requestedDeskId: String?
    // Desk occupied fields
    public let occupied: Bool?
    public let occupiedBy: String?
    public let occupiedSince: String?
    
    enum CodingKeys: String, CodingKey {
        case success, error, conflict, message, occupied
        case checkInId = "check_in_id"
        case deskId = "desk_id"
        case deskName = "desk_name"
        case checkInTime = "check_in_time"
        case currentDeskId = "current_desk_id"
        case requestedDeskId = "requested_desk_id"
        case occupiedBy = "occupied_by"
        case occupiedSince = "occupied_since"
    }
    
    /// Whether the desk is occupied by another user
    public var isDeskOccupied: Bool {
        occupied ?? false
    }
}

public struct CheckOutResponse: Codable {
    public let success: Bool
    public let checkOutTime: String?
    public let durationSeconds: Int?
    public let error: String?
    
    enum CodingKeys: String, CodingKey {
        case success, error
        case checkOutTime = "check_out_time"
        case durationSeconds = "duration_seconds"
    }
}

public struct UserStatusResponse: Codable {
    public let success: Bool
    public let checkedIn: Bool?
    public let checkInId: String?
    public let deskId: String?
    public let deskName: String?
    public let checkInTime: String?
    public let durationSeconds: Int?
    public let error: String?
    
    enum CodingKeys: String, CodingKey {
        case success, error
        case checkedIn = "checked_in"
        case checkInId = "check_in_id"
        case deskId = "desk_id"
        case deskName = "desk_name"
        case checkInTime = "check_in_time"
        case durationSeconds = "duration_seconds"
    }
}

public struct RegisterUserResponse: Codable {
    public let success: Bool
    public let userId: String
    public let username: String
    public let role: String
    
    enum CodingKeys: String, CodingKey {
        case success, username, role
        case userId = "user_id"
    }
}

// MARK: - API Error

public struct APIError: Error, LocalizedError {
    public let message: String
    public let statusCode: Int
    
    public var errorDescription: String? {
        message
    }
}

// MARK: - Request Bodies (Codable structs for API requests)

struct LoginRequest: Codable {
    let p_username: String
    let p_password: String
}

struct CheckInRequest: Codable {
    let p_desk_id: String
    let p_force_checkout: Bool
}

struct CheckOutRequest: Codable {
    let p_check_in_id: String?
}

struct UserStatusRequest: Codable {
    let p_user_id: String?
}

struct RegisterUserRequest: Codable {
    let p_username: String
    let p_password: String
    let p_role: String
}

struct CreateDeskRequest: Codable {
    let name: String
    let zone: String
    let description: String?
    let is_active: Bool
}

struct UpdateDeskRequest: Codable {
    let name: String?
    let zone: String?
    let description: String?
    let is_active: Bool?
    let deleted_at: String?
}

struct UpdateUserRequest: Codable {
    let username: String?
    let role: String?
    let is_active: Bool?
    let deleted_at: String?
}

struct UpdatePasswordRequest: Codable {
    let p_user_id: String
    let p_new_password: String
}

public struct UpdatePasswordResponse: Codable {
    public let success: Bool
    public let message: String?
    public let error: String?
}

public struct LogoutResponse: Codable {
    public let success: Bool
    public let message: String?
    public let error: String?
}

struct CreateZoneRequest: Codable {
    let name: String
    let description: String?
    let is_active: Bool
}

struct UpdateZoneRequest: Codable {
    let name: String?
    let description: String?
    let is_active: Bool?
    let deleted_at: String?
}
