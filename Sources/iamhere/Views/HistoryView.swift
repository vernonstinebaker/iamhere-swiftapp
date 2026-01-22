import SwiftUI

struct HistoryView: View {
    @StateObject private var networkMonitor = NetworkMonitor.shared
    @State private var checkIns: [CheckIn] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var searchText: String = ""
    @State private var startDate: Date = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
    @State private var endDate: Date = Date()
    @State private var showDateFilter = false
    @State private var isUsingCachedData = false
    
    private let api = API.shared
    
    private var filteredCheckIns: [CheckIn] {
        var result = checkIns
        
        // Filter by date range
        result = result.filter { checkIn in
            guard let checkInDate = Date(iso8601String: checkIn.checkInTime) else { return true }
            return checkInDate >= startDate && checkInDate <= Calendar.current.date(byAdding: .day, value: 1, to: endDate)!
        }
        
        // Filter by search text
        if !searchText.isEmpty {
            let query = searchText.lowercased()
            result = result.filter { checkIn in
                (checkIn.deskName?.lowercased().contains(query) ?? false) ||
                checkIn.deskId.lowercased().contains(query) ||
                (checkIn.deskZone?.lowercased().contains(query) ?? false)
            }
        }
        
        return result
    }
    
    private var dateRangeText: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        return "\(formatter.string(from: startDate)) - \(formatter.string(from: endDate))"
    }
    
    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.5)
                        Text("Loading history...")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if checkIns.isEmpty {
                    ContentUnavailableView(
                        "No History",
                        systemImage: "clock.badge.xmark",
                        description: Text("You haven't checked in yet")
                    )
                } else if filteredCheckIns.isEmpty {
                    ContentUnavailableView(
                        "No Results",
                        systemImage: "magnifyingglass",
                        description: Text(searchText.isEmpty ? "No check-ins in selected date range" : "No check-ins match \"\(searchText)\"")
                    )
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            // Offline Banner
                            if !networkMonitor.isConnected {
                                OfflineBanner(isUsingCachedData: isUsingCachedData)
                            }
                            
                            // Summary Header
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("\(filteredCheckIns.count)")
                                        .font(.largeTitle.bold())
                                        .foregroundStyle(
                                            LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing)
                                        )
                                    Text(searchText.isEmpty ? "Total check-ins" : "Matching check-ins")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Image(systemName: "clock.arrow.circlepath")
                                    .font(.largeTitle)
                                    .foregroundColor(.blue.opacity(0.3))
                            }
                            .padding()
                            .background(Color.cardBackground)
                            .cornerRadius(16)
                            .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
                            
                            ForEach(filteredCheckIns) { checkIn in
                                HistoryCheckInRow(checkIn: checkIn)
                            }
                        }
                        .padding()
                    }
                    .background(Color.secondaryBackground)
                }
            }
            .navigationTitle("History")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.large)
            #endif
            .searchable(text: $searchText, prompt: "Search by desk or zone")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showDateFilter = true
                    } label: {
                        Label(dateRangeText, systemImage: "calendar")
                    }
                }
            }
            .refreshable {
                await loadHistory()
            }
            .task {
                await loadHistory()
            }
            .sheet(isPresented: $showDateFilter) {
                DateRangeFilterSheet(
                    startDate: $startDate,
                    endDate: $endDate,
                    isPresented: $showDateFilter
                )
            }
        }
    }
    
    private func loadHistory() async {
        isLoading = true
        isUsingCachedData = false
        do {
            let userId = api.getCurrentUser()?.id
            let history = try await api.getCheckInHistoryWithCache(userId: userId)
            await MainActor.run {
                self.checkIns = history
                self.isLoading = false
                self.isUsingCachedData = !networkMonitor.isConnected
            }
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }
}

// MARK: - Date Range Filter Sheet

struct DateRangeFilterSheet: View {
    @Binding var startDate: Date
    @Binding var endDate: Date
    @Binding var isPresented: Bool
    
    @State private var tempStartDate: Date
    @State private var tempEndDate: Date
    
    init(startDate: Binding<Date>, endDate: Binding<Date>, isPresented: Binding<Bool>) {
        self._startDate = startDate
        self._endDate = endDate
        self._isPresented = isPresented
        self._tempStartDate = State(initialValue: startDate.wrappedValue)
        self._tempEndDate = State(initialValue: endDate.wrappedValue)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Date Range") {
                    DatePicker("From", selection: $tempStartDate, displayedComponents: .date)
                    DatePicker("To", selection: $tempEndDate, displayedComponents: .date)
                }
                
                Section {
                    Button("Last 7 Days") {
                        tempStartDate = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
                        tempEndDate = Date()
                    }
                    Button("Last 30 Days") {
                        tempStartDate = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
                        tempEndDate = Date()
                    }
                    Button("Last 90 Days") {
                        tempStartDate = Calendar.current.date(byAdding: .day, value: -90, to: Date()) ?? Date()
                        tempEndDate = Date()
                    }
                    Button("This Month") {
                        let now = Date()
                        tempStartDate = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: now)) ?? now
                        tempEndDate = now
                    }
                    Button("All Time") {
                        tempStartDate = Calendar.current.date(byAdding: .year, value: -10, to: Date()) ?? Date()
                        tempEndDate = Date()
                    }
                } header: {
                    Text("Quick Select")
                }
            }
            .navigationTitle("Filter by Date")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        startDate = tempStartDate
                        endDate = tempEndDate
                        isPresented = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - History Check-In Row

struct HistoryCheckInRow: View {
    let checkIn: CheckIn
    
    var body: some View {
        VStack(spacing: 12) {
            // Header
            HStack {
                // Desk Icon
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(
                            LinearGradient(
                                colors: [.blue, .purple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 44, height: 44)
                    
                    Image(systemName: "desktopcomputer")
                        .font(.title3)
                        .foregroundColor(.white)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(checkIn.deskName ?? checkIn.deskId)
                        .font(.headline)
                    if let zone = checkIn.deskZone {
                        Text(zone)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                // Duration Badge
                VStack(alignment: .trailing, spacing: 2) {
                    Text(checkIn.duration)
                        .font(.title3.bold())
                        .foregroundStyle(
                            LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing)
                        )
                    Text("Duration")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            Divider()
            
            // Time Details
            HStack {
                // Check In
                VStack(alignment: .leading, spacing: 4) {
                    Label("Check In", systemImage: "arrow.right.circle.fill")
                        .font(.caption)
                        .foregroundColor(.green)
                    Text(checkIn.formattedCheckInTime)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Arrow
                Image(systemName: "arrow.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                // Check Out
                VStack(alignment: .trailing, spacing: 4) {
                    Label("Check Out", systemImage: "arrow.left.circle.fill")
                        .font(.caption)
                        .foregroundColor(checkIn.checkOutTime != nil ? .orange : .gray)
                    Text(checkIn.formattedCheckOutTime)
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
}

// MARK: - Check-In Row (Reusable)

struct CheckInRow: View {
    let checkIn: CheckIn
    var showUsername: Bool = true
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(checkIn.deskName ?? checkIn.deskId)
                        .font(.headline)
                    if showUsername, let username = checkIn.username {
                        Text(username)
                            .font(.subheadline)
                            .foregroundColor(.primary.opacity(0.8))
                    }
                    Text(showUsername && checkIn.username != nil ? "Desk • User" : "Desk")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text(checkIn.duration)
                        .font(.subheadline.bold())
                        .foregroundColor(.blue)
                    Text("Duration")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(checkIn.formattedCheckInTime)
                        .font(.caption)
                    Text("Check In")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text(checkIn.formattedCheckOutTime)
                        .font(.caption)
                    Text("Check Out")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
