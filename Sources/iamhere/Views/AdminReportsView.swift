import SwiftUI

enum ReportTab: String, CaseIterable {
    case active = "Active"
    case history = "History"
    case audit = "Audit"
    
    var icon: String {
        switch self {
        case .active: return "person.wave.2.fill"
        case .history: return "clock.arrow.circlepath"
        case .audit: return "list.bullet.clipboard.fill"
        }
    }
}

struct AdminReportsView: View {
    @State private var selectedTab: ReportTab = .active
    @State private var activeCheckIns: [CheckIn] = []
    @State private var recentCheckIns: [CheckIn] = []
    @State private var auditLogs: [AuditLog] = []
    @State private var isLoading = true
    @State private var searchText: String = ""
    @State private var startDate: Date = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
    @State private var endDate: Date = Date()
    @State private var showDateFilter = false
    
    private let api = API.shared
    
    private var filteredActiveCheckIns: [CheckIn] {
        if searchText.isEmpty { return activeCheckIns }
        let query = searchText.lowercased()
        return activeCheckIns.filter { checkIn in
            (checkIn.username?.lowercased().contains(query) ?? false) ||
            (checkIn.deskName?.lowercased().contains(query) ?? false) ||
            checkIn.deskId.lowercased().contains(query)
        }
    }
    
    private var filteredRecentCheckIns: [CheckIn] {
        var result = recentCheckIns
        
        // Filter by date range
        result = result.filter { checkIn in
            guard let checkInDate = Date(iso8601String: checkIn.checkInTime) else { return true }
            return checkInDate >= startDate && checkInDate <= Calendar.current.date(byAdding: .day, value: 1, to: endDate)!
        }
        
        // Filter by search text
        if !searchText.isEmpty {
            let query = searchText.lowercased()
            result = result.filter { checkIn in
                (checkIn.username?.lowercased().contains(query) ?? false) ||
                (checkIn.deskName?.lowercased().contains(query) ?? false) ||
                checkIn.deskId.lowercased().contains(query)
            }
        }
        
        return result
    }
    
    private var filteredAuditLogs: [AuditLog] {
        var result = auditLogs
        
        // Filter by date range
        result = result.filter { log in
            guard let logDate = Date(iso8601String: log.createdAt) else { return true }
            return logDate >= startDate && logDate <= Calendar.current.date(byAdding: .day, value: 1, to: endDate)!
        }
        
        // Filter by search text
        if !searchText.isEmpty {
            let query = searchText.lowercased()
            result = result.filter { log in
                log.actionType.lowercased().contains(query) ||
                log.entityType.lowercased().contains(query) ||
                (log.detailsString?.lowercased().contains(query) ?? false)
            }
        }
        
        return result
    }
    
    private var searchPrompt: String {
        switch selectedTab {
        case .active: return "Search by user or desk"
        case .history: return "Search by user or desk"
        case .audit: return "Search by action, entity, or username"
        }
    }
    
    private var dateRangeText: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        return "\(formatter.string(from: startDate)) - \(formatter.string(from: endDate))"
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Custom Segmented Control
            segmentedControl
            
            // Tab Content
            tabContent
        }
        .navigationTitle("Reports")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.large)
        #endif
        .searchable(text: $searchText, prompt: searchPrompt)
        .toolbar {
            if selectedTab != .active {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showDateFilter = true
                    } label: {
                        Label(dateRangeText, systemImage: "calendar")
                    }
                }
            }
        }
        .refreshable {
            await loadReports()
        }
        .task {
            await loadReports()
        }
        .sheet(isPresented: $showDateFilter) {
            DateRangeFilterSheet(
                startDate: $startDate,
                endDate: $endDate,
                isPresented: $showDateFilter
            )
        }
    }
    
    private var segmentedControl: some View {
        HStack(spacing: 8) {
            ForEach(ReportTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedTab = tab
                    }
                } label: {
                    segmentLabel(for: tab)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color.secondaryBackground)
        .cornerRadius(14)
        .padding()
    }
    
    private func segmentLabel(for tab: ReportTab) -> some View {
        HStack(spacing: 6) {
            Image(systemName: tab.icon)
                .font(.caption)
            Text(tab.rawValue)
                .font(.subheadline.weight(.medium))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(segmentBackground(for: tab))
        .foregroundColor(selectedTab == tab ? .white : .secondary)
    }
    
    private func segmentBackground(for tab: ReportTab) -> some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(selectedTab == tab
                  ? LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing)
                  : LinearGradient(colors: [Color.clear], startPoint: .leading, endPoint: .trailing))
    }
    
    private var tabContent: some View {
        TabView(selection: $selectedTab) {
            ActiveCheckInsTab(
                checkIns: filteredActiveCheckIns,
                allCheckIns: activeCheckIns,
                isLoading: $isLoading,
                searchText: searchText,
                onForceCheckout: forceCheckout
            )
            .tag(ReportTab.active)
            
            RecentHistoryTab(checkIns: filteredRecentCheckIns, allCheckIns: recentCheckIns, isLoading: $isLoading, searchText: searchText)
                .tag(ReportTab.history)
            
            AuditLogsTab(logs: filteredAuditLogs, allLogs: auditLogs, isLoading: $isLoading, searchText: searchText)
                .tag(ReportTab.audit)
        }
        #if os(iOS)
        .tabViewStyle(.page(indexDisplayMode: .never))
        #endif
    }
    
    private func forceCheckout(_ checkIn: CheckIn) async {
        do {
            _ = try await api.checkOut(checkInId: checkIn.id)
            await loadReports()
        } catch {
            // Error handling - could show alert
            print("Force checkout failed: \(error)")
        }
    }
    
    private func loadReports() async {
        isLoading = true
        
        do {
            async let activeData = api.getActiveCheckIns()
            async let historyData = api.getCheckInHistory()
            async let auditData = api.getAuditLogs()
            
            let (active, history, audit) = try await (activeData, historyData, auditData)
            
            await MainActor.run {
                self.activeCheckIns = active
                self.recentCheckIns = Array(history.prefix(50))
                self.auditLogs = audit
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
            }
        }
    }
}

// MARK: - Active Check-Ins Tab

struct ActiveCheckInsTab: View {
    let checkIns: [CheckIn]
    let allCheckIns: [CheckIn]
    @Binding var isLoading: Bool
    let searchText: String
    let onForceCheckout: (CheckIn) async -> Void
    
    @State private var checkoutInProgress: String? = nil
    @State private var selectedCheckIn: CheckIn? = nil
    @State private var showCheckoutConfirm = false
    
    var body: some View {
        Group {
            if isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.5)
                    Text("Loading active check-ins...")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if allCheckIns.isEmpty {
                ContentUnavailableView(
                    "No Active Check-ins",
                    systemImage: "person.fill.questionmark",
                    description: Text("Nobody is currently checked in")
                )
            } else if checkIns.isEmpty {
                ContentUnavailableView(
                    "No Results",
                    systemImage: "magnifyingglass",
                    description: Text("No active check-ins match \"\(searchText)\"")
                )
            } else {
                List {
                    // Summary Card
                    Section {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(checkIns.count)")
                                    .font(.largeTitle.bold())
                                    .foregroundStyle(
                                        LinearGradient(colors: [.green, .teal], startPoint: .leading, endPoint: .trailing)
                                    )
                                Text(searchText.isEmpty ? "People checked in" : "Matching check-ins")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "person.wave.2.fill")
                                .font(.largeTitle)
                                .foregroundColor(.green.opacity(0.3))
                        }
                    }
                    
                    Section {
                        ForEach(checkIns) { checkIn in
                            Button {
                                selectedCheckIn = checkIn
                                showCheckoutConfirm = true
                            } label: {
                                HStack {
                                    ActiveCheckInRow(checkIn: checkIn, isCheckingOut: checkoutInProgress == checkIn.id)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundColor(.secondary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                #if os(iOS)
                .listStyle(.insetGrouped)
                #else
                .listStyle(.inset)
                #endif
                .confirmationDialog(
                    "Force Check Out",
                    isPresented: $showCheckoutConfirm,
                    titleVisibility: .visible,
                    presenting: selectedCheckIn
                ) { checkIn in
                    Button("Check Out \(checkIn.username ?? "User")", role: .destructive) {
                        Task {
                            checkoutInProgress = checkIn.id
                            await onForceCheckout(checkIn)
                            checkoutInProgress = nil
                        }
                    }
                    Button("Cancel", role: .cancel) {}
                } message: { checkIn in
                    Text("This will immediately check out \(checkIn.username ?? "this user") from \(checkIn.deskName ?? "their desk").")
                }
            }
        }
    }
}

// MARK: - Active Check-In Row

struct ActiveCheckInRow: View {
    let checkIn: CheckIn
    var isCheckingOut: Bool = false
    
    var body: some View {
        HStack(spacing: 16) {
            // Avatar
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.green, .teal],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 50, height: 50)
                
                if isCheckingOut {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text(String((checkIn.username ?? "?").prefix(1).uppercased()))
                        .font(.title2.bold())
                        .foregroundColor(.white)
                }
            }
            
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(checkIn.username ?? "Unknown User")
                        .font(.headline)
                    
                    Spacer()
                    
                    Text(formatDuration(checkIn.durationSeconds ?? 0))
                        .font(.subheadline.bold())
                        .foregroundColor(.green)
                }
                
                HStack(spacing: 12) {
                    Label(checkIn.deskName ?? checkIn.deskId, systemImage: "desktopcomputer")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("Since \(formatTime(checkIn.checkInTime))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .opacity(isCheckingOut ? 0.6 : 1.0)
    }
    
    private func formatDuration(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        return hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes)m"
    }
    
    private func formatTime(_ dateString: String) -> String {
        guard let date = Date(iso8601String: dateString) else { return "-" }
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Recent History Tab

struct RecentHistoryTab: View {
    let checkIns: [CheckIn]
    let allCheckIns: [CheckIn]
    @Binding var isLoading: Bool
    let searchText: String
    
    var body: some View {
        Group {
            if isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.5)
                    Text("Loading history...")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if allCheckIns.isEmpty {
                ContentUnavailableView(
                    "No History",
                    systemImage: "clock.badge.xmark",
                    description: Text("No check-in history available")
                )
            } else if checkIns.isEmpty {
                ContentUnavailableView(
                    "No Results",
                    systemImage: "magnifyingglass",
                    description: Text("No history matches \"\(searchText)\"")
                )
            } else {
                List {
                    ForEach(checkIns) { checkIn in
                        CheckInRow(checkIn: checkIn)
                    }
                }
                #if os(iOS)
                .listStyle(.insetGrouped)
                #else
                .listStyle(.inset)
                #endif
            }
        }
    }
}

// MARK: - Audit Logs Tab

struct AuditLogsTab: View {
    let logs: [AuditLog]
    let allLogs: [AuditLog]
    @Binding var isLoading: Bool
    let searchText: String
    
    var body: some View {
        Group {
            if isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.5)
                    Text("Loading audit logs...")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if allLogs.isEmpty {
                ContentUnavailableView(
                    "No Audit Logs",
                    systemImage: "doc.text.magnifyingglass",
                    description: Text("No audit logs available")
                )
            } else if logs.isEmpty {
                ContentUnavailableView(
                    "No Results",
                    systemImage: "magnifyingglass",
                    description: Text("No audit logs match \"\(searchText)\"")
                )
            } else {
                List {
                    ForEach(logs) { log in
                        AuditLogRow(log: log)
                    }
                }
                #if os(iOS)
                .listStyle(.insetGrouped)
                #else
                .listStyle(.inset)
                #endif
            }
        }
    }
}

// MARK: - Audit Log Row

struct AuditLogRow: View {
    let log: AuditLog
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                // Action Badge
                Text(log.actionType.uppercased())
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(actionColor.opacity(0.15))
                    )
                    .foregroundColor(actionColor)
                
                // Entity Type Badge
                Text(log.entityType.replacingOccurrences(of: "_", with: " ").capitalized)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(Color.secondary.opacity(0.15))
                    )
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Text(formatDate(log.createdAt))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            // Formatted details based on action/entity type
            if let formattedDetails = formatDetails() {
                HStack {
                    Image(systemName: entityIcon)
                        .foregroundColor(.secondary)
                    Text(formattedDetails.primary)
                        .font(.subheadline)
                }
                
                if let secondary = formattedDetails.secondary {
                    Text(secondary)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Show who performed the action (for non-login/logout)
            if log.actionType != "login" && log.actionType != "logout" {
                if let adminUsername = log.adminUsername {
                    Label("By: \(adminUsername)", systemImage: "person.badge.shield.checkmark")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
    
    private struct FormattedDetails {
        let primary: String
        var secondary: String? = nil
    }
    
    private func formatDetails() -> FormattedDetails? {
        // Login/logout - no details needed, admin_username already shows who
        if log.actionType == "login" || log.actionType == "logout" {
            if let username = log.adminUsername {
                return FormattedDetails(primary: username)
            }
            return nil
        }
        
        guard let details = log.details else { return nil }
        
        // Check-in entity
        if log.entityType == "check_in" {
            let username = details["username"]?.value as? String
            let deskName = details["desk_name"]?.value as? String
            let deskZone = details["desk_zone"]?.value as? String
            let forced = details["forced"]?.value as? Bool ?? false
            let durationSec = details["duration_seconds"]?.value as? Int
            
            if log.actionType == "create" {
                // Check-in
                var parts: [String] = []
                if let u = username { parts.append(u) }
                if let d = deskName { parts.append("→ \(d)") }
                if let z = deskZone { parts.append("(\(z))") }
                return parts.isEmpty ? nil : FormattedDetails(primary: parts.joined(separator: " "))
            } else if log.actionType == "update" {
                // Check-out
                var parts: [String] = []
                if let u = username { parts.append(u) }
                if let d = deskName { parts.append("← \(d)") }
                if forced { parts.append("[forced]") }
                var secondary: String? = nil
                if let dur = durationSec {
                    let hours = dur / 3600
                    let minutes = (dur % 3600) / 60
                    secondary = hours > 0 ? "Duration: \(hours)h \(minutes)m" : "Duration: \(minutes)m"
                }
                return parts.isEmpty ? nil : FormattedDetails(primary: parts.joined(separator: " "), secondary: secondary)
            }
        }
        
        // User entity
        if log.entityType == "user" {
            let username = details["username"]?.value as? String
            let role = details["role"]?.value as? String
            let softDelete = details["soft_delete"]?.value as? Bool ?? false
            
            if log.actionType == "create", let u = username {
                return FormattedDetails(primary: "Created \"\(u)\"", secondary: role != nil ? "Role: \(role!)" : nil)
            } else if log.actionType == "delete", let u = username {
                return FormattedDetails(primary: "Deleted \"\(u)\"", secondary: softDelete ? "(soft delete)" : nil)
            } else if log.actionType == "update", let u = username {
                if let changes = details["changes"]?.value as? [[String: Any]], !changes.isEmpty {
                    let changeStr = changes.compactMap { change -> String? in
                        guard let field = change["field"] as? String else { return nil }
                        let old = change["old"]
                        let new = change["new"]
                        return "\(field): \(old ?? "nil") → \(new ?? "nil")"
                    }.joined(separator: ", ")
                    return FormattedDetails(primary: "Updated \"\(u)\"", secondary: changeStr.isEmpty ? nil : changeStr)
                }
                return FormattedDetails(primary: "Updated \"\(u)\"")
            }
        }
        
        // Desk entity
        if log.entityType == "desk" {
            let name = details["name"]?.value as? String
            let zone = details["zone"]?.value as? String
            let softDelete = details["soft_delete"]?.value as? Bool ?? false
            
            if log.actionType == "create", let n = name {
                return FormattedDetails(primary: "Created \"\(n)\"", secondary: zone != nil ? "Zone: \(zone!)" : nil)
            } else if log.actionType == "delete", let n = name {
                return FormattedDetails(primary: "Deleted \"\(n)\"", secondary: softDelete ? "(soft delete)" : nil)
            } else if log.actionType == "update", let n = name {
                if let changes = details["changes"]?.value as? [[String: Any]], !changes.isEmpty {
                    let changeStr = changes.compactMap { change -> String? in
                        guard let field = change["field"] as? String else { return nil }
                        let old = change["old"]
                        let new = change["new"]
                        return "\(field): \(old ?? "nil") → \(new ?? "nil")"
                    }.joined(separator: ", ")
                    return FormattedDetails(primary: "Updated \"\(n)\"", secondary: changeStr.isEmpty ? nil : changeStr)
                }
                return FormattedDetails(primary: "Updated \"\(n)\"")
            }
        }
        
        // Zone entity
        if log.entityType == "zone" {
            let name = details["name"]?.value as? String
            let softDelete = details["soft_delete"]?.value as? Bool ?? false
            
            if log.actionType == "create", let n = name {
                return FormattedDetails(primary: "Created \"\(n)\"")
            } else if log.actionType == "delete", let n = name {
                return FormattedDetails(primary: "Deleted \"\(n)\"", secondary: softDelete ? "(soft delete)" : nil)
            } else if log.actionType == "update", let n = name {
                if let changes = details["changes"]?.value as? [[String: Any]], !changes.isEmpty {
                    let changeStr = changes.compactMap { change -> String? in
                        guard let field = change["field"] as? String else { return nil }
                        let old = change["old"]
                        let new = change["new"]
                        return "\(field): \(old ?? "nil") → \(new ?? "nil")"
                    }.joined(separator: ", ")
                    return FormattedDetails(primary: "Updated \"\(n)\"", secondary: changeStr.isEmpty ? nil : changeStr)
                }
                return FormattedDetails(primary: "Updated \"\(n)\"")
            }
        }
        
        // Fallback
        return nil
    }
    
    private var actionColor: Color {
        switch log.actionType.lowercased() {
        case "create": return .blue
        case "delete": return .red
        case "update": return .orange
        case "login": return .green
        case "logout": return .gray
        default: return .purple
        }
    }
    
    private var entityIcon: String {
        switch log.entityType.lowercased() {
        case "user": return "person.fill"
        case "desk": return "desktopcomputer"
        case "check_in": return "arrow.right.circle.fill"
        case "zone": return "rectangle.3.group.fill"
        default: return "doc.fill"
        }
    }
    
    private func formatDate(_ dateString: String) -> String {
        guard let date = Date(iso8601String: dateString) else { return dateString }
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
