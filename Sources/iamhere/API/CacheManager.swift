import Foundation
import Network

/// Manages local caching of data for offline support
actor CacheManager {
    static let shared = CacheManager()
    
    private let userDefaults = UserDefaults.standard
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    
    private init() {}
    
    // MARK: - Cache Keys
    
    private enum CacheKey {
        static let desks = "cache_desks"
        static let zones = "cache_zones"
        static let checkInHistory = "cache_check_in_history"
        static let lastSyncTimestamp = "cache_last_sync_"
        static let cacheExpiry: TimeInterval = 3600 // 1 hour default
    }
    
    // MARK: - Generic Cache Operations
    
    func cache<T: Codable>(_ data: T, forKey key: String) {
        do {
            let encoded = try encoder.encode(data)
            userDefaults.set(encoded, forKey: key)
            userDefaults.set(Date().timeIntervalSince1970, forKey: CacheKey.lastSyncTimestamp + key)
        } catch {
            print("CacheManager: Failed to cache data for key \(key): \(error)")
        }
    }
    
    func retrieve<T: Codable>(forKey key: String, as type: T.Type) -> T? {
        guard let data = userDefaults.data(forKey: key) else { return nil }
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            print("CacheManager: Failed to retrieve data for key \(key): \(error)")
            return nil
        }
    }
    
    func isCacheValid(forKey key: String, maxAge: TimeInterval = CacheKey.cacheExpiry) -> Bool {
        let lastSync = userDefaults.double(forKey: CacheKey.lastSyncTimestamp + key)
        guard lastSync > 0 else { return false }
        return Date().timeIntervalSince1970 - lastSync < maxAge
    }
    
    func clearCache(forKey key: String) {
        userDefaults.removeObject(forKey: key)
        userDefaults.removeObject(forKey: CacheKey.lastSyncTimestamp + key)
    }
    
    func clearAllCache() {
        clearCache(forKey: CacheKey.desks)
        clearCache(forKey: CacheKey.zones)
        clearCache(forKey: CacheKey.checkInHistory)
    }
    
    // MARK: - Typed Cache Operations
    
    func cacheDesks(_ desks: [Desk]) {
        cache(desks, forKey: CacheKey.desks)
    }
    
    func getCachedDesks() -> [Desk]? {
        retrieve(forKey: CacheKey.desks, as: [Desk].self)
    }
    
    func isDesksValid(maxAge: TimeInterval = CacheKey.cacheExpiry) -> Bool {
        isCacheValid(forKey: CacheKey.desks, maxAge: maxAge)
    }
    
    func cacheZones(_ zones: [Zone]) {
        cache(zones, forKey: CacheKey.zones)
    }
    
    func getCachedZones() -> [Zone]? {
        retrieve(forKey: CacheKey.zones, as: [Zone].self)
    }
    
    func isZonesValid(maxAge: TimeInterval = CacheKey.cacheExpiry) -> Bool {
        isCacheValid(forKey: CacheKey.zones, maxAge: maxAge)
    }
    
    func cacheHistory(_ history: [CheckIn]) {
        cache(history, forKey: CacheKey.checkInHistory)
    }
    
    func getCachedHistory() -> [CheckIn]? {
        retrieve(forKey: CacheKey.checkInHistory, as: [CheckIn].self)
    }
    
    func isHistoryValid(maxAge: TimeInterval = CacheKey.cacheExpiry) -> Bool {
        isCacheValid(forKey: CacheKey.checkInHistory, maxAge: maxAge)
    }
    
    func getLastSyncTime(forKey key: String) -> Date? {
        let timestamp = userDefaults.double(forKey: CacheKey.lastSyncTimestamp + key)
        guard timestamp > 0 else { return nil }
        return Date(timeIntervalSince1970: timestamp)
    }
}

/// Monitors network connectivity
@MainActor
class NetworkMonitor: ObservableObject {
    static let shared = NetworkMonitor()
    
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "NetworkMonitor")
    
    @Published private(set) var isConnected: Bool = true
    @Published private(set) var connectionType: ConnectionType = .unknown
    
    enum ConnectionType {
        case wifi
        case cellular
        case ethernet
        case unknown
    }
    
    private init() {
        startMonitoring()
    }
    
    func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor in
                self?.isConnected = path.status == .satisfied
                self?.connectionType = self?.getConnectionType(path) ?? .unknown
            }
        }
        monitor.start(queue: queue)
    }
    
    func stopMonitoring() {
        monitor.cancel()
    }
    
    private func getConnectionType(_ path: NWPath) -> ConnectionType {
        if path.usesInterfaceType(.wifi) {
            return .wifi
        } else if path.usesInterfaceType(.cellular) {
            return .cellular
        } else if path.usesInterfaceType(.wiredEthernet) {
            return .ethernet
        }
        return .unknown
    }
}

/// Extension for handling offline-first data fetching
extension API {
    /// Fetch desks with caching support
    func getDesksWithCache() async throws -> [Desk] {
        let cache = CacheManager.shared
        let isOnline = await NetworkMonitor.shared.isConnected
        
        if isOnline {
            // Online: fetch from server and cache
            do {
                let desks = try await getDesks()
                await cache.cacheDesks(desks)
                return desks
            } catch {
                // If network request fails, try cache
                if let cached = await cache.getCachedDesks() {
                    return cached
                }
                throw error
            }
        } else {
            // Offline: use cache
            if let cached = await cache.getCachedDesks() {
                return cached
            }
            throw APIError(message: "No internet connection and no cached data", statusCode: 0)
        }
    }
    
    /// Fetch zones with caching support
    func getZonesWithCache(isActive: Bool? = nil) async throws -> [Zone] {
        let cache = CacheManager.shared
        let isOnline = await NetworkMonitor.shared.isConnected
        
        if isOnline {
            do {
                let zones = try await getZones(isActive: isActive)
                await cache.cacheZones(zones)
                return zones
            } catch {
                if let cached = await cache.getCachedZones() {
                    if let isActive = isActive {
                        return cached.filter { $0.isActive == isActive }
                    }
                    return cached
                }
                throw error
            }
        } else {
            if let cached = await cache.getCachedZones() {
                if let isActive = isActive {
                    return cached.filter { $0.isActive == isActive }
                }
                return cached
            }
            throw APIError(message: "No internet connection and no cached data", statusCode: 0)
        }
    }
    
    /// Fetch check-in history with caching support
    func getCheckInHistoryWithCache(userId: String? = nil) async throws -> [CheckIn] {
        let cache = CacheManager.shared
        let isOnline = await NetworkMonitor.shared.isConnected
        
        if isOnline {
            do {
                let history = try await getCheckInHistory(userId: userId)
                if userId == nil || userId == getCurrentUser()?.id {
                    // Only cache user's own history
                    await cache.cacheHistory(history)
                }
                return history
            } catch {
                if let cached = await cache.getCachedHistory() {
                    return cached
                }
                throw error
            }
        } else {
            if let cached = await cache.getCachedHistory() {
                return cached
            }
            throw APIError(message: "No internet connection and no cached data", statusCode: 0)
        }
    }
}
