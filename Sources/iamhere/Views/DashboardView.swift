import SwiftUI
import Foundation

// MARK: - Cross-Platform Colors

extension Color {
    static var cardBackground: Color {
        #if os(macOS)
        Color(NSColor.controlBackgroundColor)
        #else
        Color(UIColor.systemBackground)
        #endif
    }
    
    static var secondaryBackground: Color {
        #if os(macOS)
        Color(NSColor.windowBackgroundColor)
        #else
        Color(UIColor.secondarySystemBackground)
        #endif
    }
    
    static var tertiaryBackground: Color {
        #if os(macOS)
        Color(NSColor.controlBackgroundColor).opacity(0.5)
        #else
        Color(UIColor.tertiarySystemBackground)
        #endif
    }
}

// MARK: - Dashboard View

struct DashboardView: View {
    @EnvironmentObject var authManager: AuthManager
    @StateObject private var networkMonitor = NetworkMonitor.shared
    @State private var status: UserStatusResponse?
    @State private var desks: [Desk] = []
    @State private var occupiedDeskIds: Set<String> = []  // Track which desks are occupied
    @State private var deskOccupants: [String: String] = [:]  // desk_id -> username
    @State private var selectedDeskId: String?
    @State private var isLoading = true
    @State private var isCheckingIn = false
    @State private var isCheckingOut = false
    @State private var errorMessage: String?
    @State private var successMessage: String?
    @State private var showConflictAlert = false
    @State private var conflictDeskName: String?
    @State private var isUsingCachedData = false
    
    private let api = API.shared
    
    var selectedDesk: Desk? {
        desks.first { $0.id == selectedDeskId }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Offline Banner
                    if !networkMonitor.isConnected {
                        OfflineBanner(isUsingCachedData: isUsingCachedData)
                    }
                    
                    if isLoading {
                        loadingView
                    } else {
                        // Messages
                        if let error = errorMessage {
                            AlertBanner(message: error, type: .error) {
                                errorMessage = nil
                            }
                        }
                        
                        if let success = successMessage {
                            AlertBanner(message: success, type: .success) {
                                successMessage = nil
                            }
                        }
                        
                        // Welcome Header
                        welcomeHeader
                        
                        // Status Card
                        statusCard
                        
                        // Quick Actions
                        quickActionsCard
                        
                        // Desk Selection (if not checked in)
                        if !(status?.checkedIn ?? false) {
                            deskSelectionCard
                        }
                    }
                }
                .padding()
            }
            .background(Color.secondaryBackground)
            .navigationTitle("Dashboard")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.large)
            #endif
            .refreshable {
                await loadData()
            }
            .task {
                await loadData()
            }
            .alert("Already Checked In", isPresented: $showConflictAlert) {
                Button("Check Out & Check In", role: .destructive) {
                    Task { await forceCheckIn() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You're currently checked in to \(conflictDeskName ?? "another desk"). Do you want to check out and check in to the new desk?")
            }
        }
    }
    
    // MARK: - Subviews
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            Text("Loading your status...")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 300)
    }
    
    private var welcomeHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Welcome back,")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Text(authManager.currentUser?.username ?? "User")
                    .font(.title.bold())
            }
            
            Spacer()
            
            // User Avatar
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [.blue, .purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 50, height: 50)
                
                Text(String(authManager.currentUser?.username.prefix(1).uppercased() ?? "U"))
                    .font(.title2.bold())
                    .foregroundColor(.white)
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
    
    private var statusCard: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Current Status")
                        .font(.headline)
                    Text(status?.checkedIn == true ? "You're at your desk" : "You're not checked in")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                statusBadge
            }
            
            if let checkedIn = status?.checkedIn, checkedIn {
                Divider()
                
                HStack(spacing: 20) {
                    statusInfoItem(
                        icon: "desktopcomputer",
                        title: "Desk",
                        value: status?.deskName ?? status?.deskId ?? "Unknown"
                    )
                    
                    Divider()
                        .frame(height: 40)
                    
                    statusInfoItem(
                        icon: "clock.fill",
                        title: "Duration",
                        value: formatDuration(status?.durationSeconds ?? 0)
                    )
                    
                    Divider()
                        .frame(height: 40)
                    
                    statusInfoItem(
                        icon: "calendar",
                        title: "Since",
                        value: formatTime(status?.checkInTime)
                    )
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.cardBackground)
                .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    status?.checkedIn == true
                        ? LinearGradient(colors: [.green.opacity(0.5), .green.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        : LinearGradient(colors: [.gray.opacity(0.2), .gray.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 2
                )
        )
    }
    
    private var statusBadge: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(status?.checkedIn == true ? Color.green : Color.gray)
                .frame(width: 8, height: 8)
            
            Text(status?.checkedIn == true ? "Checked In" : "Not Checked In")
                .font(.caption.bold())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(status?.checkedIn == true ? Color.green.opacity(0.15) : Color.gray.opacity(0.15))
        )
        .foregroundColor(status?.checkedIn == true ? .green : .gray)
    }
    
    private func statusInfoItem(icon: String, title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.blue)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.subheadline.bold())
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
    
    private var quickActionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Actions")
                .font(.headline)
            
            if status?.checkedIn == true {
                // Check Out Button
                Button(action: { Task { await handleCheckOut() } }) {
                    HStack {
                        if isCheckingOut {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Image(systemName: "arrow.right.square.fill")
                        }
                        Text(isCheckingOut ? "Checking Out..." : "Check Out")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        LinearGradient(
                            colors: isCheckingOut || !networkMonitor.isConnected ? [.gray, .gray] : [.orange, .red],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .disabled(isCheckingOut || !networkMonitor.isConnected)
                
                if !networkMonitor.isConnected {
                    Text("Check-out unavailable while offline")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
    
    private var deskSelectionCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "desktopcomputer")
                    .font(.title2)
                    .foregroundColor(.blue)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Check In to a Desk")
                        .font(.headline)
                    Text("Select your desk and check in")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Desk Grid
            if desks.isEmpty {
                Text("No desks available")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                // Group desks by zone
                let zones = Dictionary(grouping: desks, by: { $0.zone })
                
                ForEach(zones.keys.sorted(), id: \.self) { zone in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(zone)
                            .font(.subheadline.bold())
                            .foregroundColor(.secondary)
                        
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 12) {
                            ForEach(zones[zone] ?? []) { desk in
                                let isOccupied = occupiedDeskIds.contains(desk.id)
                                let occupantName = deskOccupants[desk.id]
                                DeskCard(
                                    desk: desk,
                                    isSelected: selectedDeskId == desk.id,
                                    isOccupied: isOccupied,
                                    occupiedBy: occupantName,
                                    onTap: {
                                        if !isOccupied {
                                            selectedDeskId = desk.id
                                        }
                                    }
                                )
                            }
                        }
                    }
                }
            }
            
            // Check In Button
            Button(action: { Task { await handleCheckIn() } }) {
                HStack {
                    if isCheckingIn {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Image(systemName: "checkmark.circle.fill")
                    }
                    Text(isCheckingIn ? "Checking In..." : "Check In")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    LinearGradient(
                        colors: (selectedDeskId != nil && networkMonitor.isConnected) ? [.blue, .purple] : [.gray, .gray],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            .disabled(selectedDeskId == nil || isCheckingIn || !networkMonitor.isConnected)
            
            if !networkMonitor.isConnected {
                Text("Check-in unavailable while offline")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
    
    // MARK: - Actions
    
    func loadData() async {
        isLoading = true
        errorMessage = nil
        isUsingCachedData = false
        
        do {
            // Use cached desks data for offline support
            async let statusData = api.getStatus()
            async let desksData = api.getDesksWithCache()
            async let activeCheckInsData = api.getActiveCheckIns()
            
            let (statusResult, desksResult, activeCheckIns) = try await (statusData, desksData, activeCheckInsData)
            
            // Build set of occupied desk IDs (excluding current user's desk)
            let currentUserId = authManager.currentUser?.id
            var occupied = Set<String>()
            var occupants: [String: String] = [:]
            
            for checkIn in activeCheckIns {
                // Don't mark the current user's desk as occupied
                if checkIn.userId != currentUserId {
                    occupied.insert(checkIn.deskId)
                    occupants[checkIn.deskId] = checkIn.username ?? "Someone"
                }
            }
            
            await MainActor.run {
                self.status = statusResult
                self.desks = desksResult.filter { $0.isActive }
                self.occupiedDeskIds = occupied
                self.deskOccupants = occupants
                self.isLoading = false
                // Check if we're using cached data (offline)
                self.isUsingCachedData = !networkMonitor.isConnected
            }
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }
    
    func handleCheckIn() async {
        guard let deskId = selectedDeskId else { return }
        
        isCheckingIn = true
        errorMessage = nil
        successMessage = nil
        
        do {
            let response = try await api.checkIn(deskId: deskId, forceCheckout: false)
            
            if response.success {
                await MainActor.run {
                    successMessage = "Successfully checked in to \(response.deskName ?? "desk")!"
                    selectedDeskId = nil
                    isCheckingIn = false
                }
                await loadData()
            } else if response.conflict == true {
                await MainActor.run {
                    conflictDeskName = response.currentDeskId
                    showConflictAlert = true
                    isCheckingIn = false
                }
            } else {
                await MainActor.run {
                    errorMessage = response.error ?? "Check-in failed"
                    isCheckingIn = false
                }
            }
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
                isCheckingIn = false
            }
        }
    }
    
    func forceCheckIn() async {
        guard let deskId = selectedDeskId else { return }
        
        isCheckingIn = true
        
        do {
            let response = try await api.checkIn(deskId: deskId, forceCheckout: true)
            
            if response.success {
                await MainActor.run {
                    successMessage = "Checked out from previous desk and checked in!"
                    selectedDeskId = nil
                    isCheckingIn = false
                }
                await loadData()
            } else {
                await MainActor.run {
                    errorMessage = response.error ?? "Check-in failed"
                    isCheckingIn = false
                }
            }
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
                isCheckingIn = false
            }
        }
    }
    
    func handleCheckOut() async {
        isCheckingOut = true
        errorMessage = nil
        successMessage = nil
        
        do {
            let response = try await api.checkOut(checkInId: status?.checkInId)
            
            if response.success {
                let duration = formatDuration(response.durationSeconds ?? 0)
                await MainActor.run {
                    successMessage = "Checked out! Total time: \(duration)"
                    isCheckingOut = false
                }
                await loadData()
            } else {
                await MainActor.run {
                    errorMessage = response.error ?? "Check-out failed"
                    isCheckingOut = false
                }
            }
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
                isCheckingOut = false
            }
        }
    }
    
    // MARK: - Helpers
    
    private func formatDuration(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }
    
    private func formatTime(_ dateString: String?) -> String {
        guard let dateString = dateString,
              let date = Date(iso8601String: dateString) else {
            return "-"
        }
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Desk Card

struct DeskCard: View {
    let desk: Desk
    let isSelected: Bool
    let isOccupied: Bool
    let occupiedBy: String?
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                Image(systemName: isOccupied ? "person.fill" : "desktopcomputer")
                    .font(.title2)
                    .foregroundColor(cardIconColor)
                
                Text(desk.name)
                    .font(.subheadline.bold())
                    .foregroundColor(cardTextColor)
                    .lineLimit(1)
                
                if isOccupied, let occupant = occupiedBy {
                    Text(occupant)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(cardBackground)
            .overlay(cardBorder)
        }
        .buttonStyle(.plain)
        .disabled(isOccupied)
    }
    
    private var cardIconColor: Color {
        if isOccupied {
            return .gray
        } else if isSelected {
            return .white
        } else {
            return .blue
        }
    }
    
    private var cardTextColor: Color {
        if isOccupied {
            return .gray
        } else if isSelected {
            return .white
        } else {
            return .primary
        }
    }
    
    @ViewBuilder
    private var cardBackground: some View {
        if isOccupied {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.gray.opacity(0.15))
        } else if isSelected {
            RoundedRectangle(cornerRadius: 12)
                .fill(LinearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
        } else {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.tertiaryBackground)
        }
    }
    
    private var cardBorder: some View {
        RoundedRectangle(cornerRadius: 12)
            .stroke(isSelected ? Color.clear : Color.gray.opacity(0.2), lineWidth: 1)
    }
}

// MARK: - Alert Banner

enum AlertType {
    case error, success, warning
    
    var color: Color {
        switch self {
        case .error: return .red
        case .success: return .green
        case .warning: return .orange
        }
    }
    
    var icon: String {
        switch self {
        case .error: return "exclamationmark.triangle.fill"
        case .success: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.circle.fill"
        }
    }
}

struct AlertBanner: View {
    let message: String
    let type: AlertType
    let onDismiss: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: type.icon)
                .font(.title3)
            
            Text(message)
                .font(.subheadline)
            
            Spacer()
            
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.caption.bold())
            }
        }
        .foregroundColor(type.color)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(type.color.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(type.color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - Info Row (Reusable)

struct InfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
    }
}

// MARK: - Offline Banner

struct OfflineBanner: View {
    let isUsingCachedData: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "wifi.slash")
                .font(.title3)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("You're Offline")
                    .font(.subheadline.bold())
                if isUsingCachedData {
                    Text("Showing cached data")
                        .font(.caption)
                        .foregroundColor(.orange.opacity(0.8))
                }
            }
            
            Spacer()
        }
        .foregroundColor(.orange)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.orange.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.orange.opacity(0.3), lineWidth: 1)
                )
        )
    }
}
