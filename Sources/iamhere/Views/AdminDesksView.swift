import SwiftUI

struct AdminDesksView: View {
    @State private var desks: [Desk] = []
    @State private var zones: [Zone] = []
    @State private var isLoading = true
    @State private var showAddSheet = false
    @State private var showDeleteConfirm = false
    @State private var newDesk = NewDesk()
    @State private var selectedDesk: Desk?
    @State private var deskToDelete: Desk?
    @State private var errorMessage: String?
    @State private var searchText: String = ""
    
    private let api = API.shared
    
    private var filteredDesks: [Desk] {
        if searchText.isEmpty {
            return desks
        }
        let query = searchText.lowercased()
        return desks.filter { desk in
            desk.name.lowercased().contains(query) ||
            desk.zone.lowercased().contains(query) ||
            (desk.description?.lowercased().contains(query) ?? false)
        }
    }
    
    private var desksByZone: [(String, [Desk])] {
        let grouped = Dictionary(grouping: filteredDesks, by: { $0.zone })
        return grouped.keys.sorted().map { ($0, grouped[$0] ?? []) }
    }
    
    var body: some View {
        Group {
            if isLoading {
                loadingView
            } else if desks.isEmpty {
                emptyView
            } else if filteredDesks.isEmpty {
                ContentUnavailableView(
                    "No Results",
                    systemImage: "magnifyingglass",
                    description: Text("No desks match \"\(searchText)\"")
                )
            } else {
                desksList
            }
        }
        .navigationTitle("Desks")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.large)
        #endif
        .searchable(text: $searchText, prompt: "Search desks")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showAddSheet = true
                    newDesk = NewDesk()
                } label: {
                    Label("Add Desk", systemImage: "plus.circle.fill")
                }
                .tint(.blue)
            }
        }
        .refreshable {
            await loadData()
        }
        .task {
            await loadData()
        }
        .sheet(isPresented: $showAddSheet) {
            AddDeskSheet(desk: $newDesk, zones: zones, isPresented: $showAddSheet) {
                Task { await loadDesks() }
            }
        }
        .sheet(item: $selectedDesk) { desk in
            EditDeskSheet(desk: desk, zones: zones, onDismiss: {
                Task { await loadDesks() }
            }) {
                selectedDesk = nil
            }
        }
        .alert("Delete Desk", isPresented: $showDeleteConfirm, presenting: deskToDelete) { desk in
            Button("Delete", role: .destructive) {
                Task { await deleteDesk(desk.id) }
            }
            Button("Cancel", role: .cancel) {}
        } message: { desk in
            Text("Are you sure you want to delete \"\(desk.name)\"? This action cannot be undone from the app.")
        }
    }
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            Text("Loading desks...")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var emptyView: some View {
        ContentUnavailableView(
            "No Desks",
            systemImage: "desktopcomputer.trianglebadge.exclamationmark",
            description: Text("No desks have been configured yet")
        )
    }
    
    private var desksList: some View {
        List {
            ForEach(desksByZone, id: \.0) { zoneName, zoneDesks in
                Section(zoneName) {
                    ForEach(zoneDesks) { desk in
                        DeskRow(desk: desk)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedDesk = desk
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    deskToDelete = desk
                                    showDeleteConfirm = true
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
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
    
    private func loadData() async {
        isLoading = true
        async let desksTask = api.getDesks()
        async let zonesTask = api.getZones(isActive: true)
        
        do {
            let (loadedDesks, loadedZones) = try await (desksTask, zonesTask)
            await MainActor.run {
                self.desks = loadedDesks
                self.zones = loadedZones
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }
    
    private func loadDesks() async {
        do {
            let loadedDesks = try await api.getDesks()
            await MainActor.run {
                self.desks = loadedDesks
            }
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
            }
        }
    }
    
    private func deleteDesk(_ deskId: String) async {
        do {
            _ = try await api.deleteDesk(id: deskId)
            await loadDesks()
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
            }
        }
    }
}

// MARK: - Desk Row

struct DeskRow: View {
    let desk: Desk
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(
                        LinearGradient(
                            colors: desk.isActive ? [.green, .teal] : [.gray, .gray.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 50, height: 50)
                
                Image(systemName: "desktopcomputer")
                    .font(.title2)
                    .foregroundColor(.white)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(desk.name)
                        .font(.headline)
                    
                    if !desk.isActive {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundColor(.orange)
                            .font(.caption)
                    }
                }
                
                HStack(spacing: 8) {
                    // Zone Badge
                    Label(desk.zone, systemImage: "mappin.circle.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    // Status Badge
                    Text(desk.isActive ? "Active" : "Inactive")
                        .font(.caption.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(desk.isActive ? Color.green.opacity(0.15) : Color.red.opacity(0.15))
                        )
                        .foregroundColor(desk.isActive ? .green : .red)
                }
                
                if let description = desk.description, !description.isEmpty {
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
        .opacity(desk.isActive ? 1.0 : 0.7)
    }
}

// MARK: - New Desk Model

struct NewDesk {
    var name: String = ""
    var zone: String = ""
    var description: String = ""
    var isActive: Bool = true
}

// MARK: - Add Desk Sheet

struct AddDeskSheet: View {
    @Binding var desk: NewDesk
    let zones: [Zone]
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
                    TextField("Desk Name", text: $desk.name)
                    
                    if zones.isEmpty {
                        TextField("Zone", text: $desk.zone)
                            .foregroundColor(.secondary)
                    } else {
                        Picker("Zone", selection: $desk.zone) {
                            Text("Select a zone").tag("")
                            ForEach(zones) { zone in
                                Text(zone.name).tag(zone.name)
                            }
                        }
                    }
                    
                    TextField("Description (optional)", text: $desk.description)
                    Toggle("Active", isOn: $desk.isActive)
                } header: {
                    Text("Desk Details")
                } footer: {
                    if zones.isEmpty {
                        Text("No zones configured. Create zones in the Zones tab to use the picker.")
                            .foregroundColor(.orange)
                    }
                }
            }
            .navigationTitle("Add Desk")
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
                        Task { await createDesk() }
                    }
                    .disabled(desk.name.isEmpty || desk.zone.isEmpty || isCreating)
                    .fontWeight(.semibold)
                }
            }
        }
    }
    
    private func createDesk() async {
        isCreating = true
        errorMessage = nil
        
        do {
            _ = try await api.createDesk(
                name: desk.name,
                zone: desk.zone,
                description: desk.description.isEmpty ? nil : desk.description,
                isActive: desk.isActive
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

// MARK: - Edit Desk Sheet

struct EditDeskSheet: View {
    let desk: Desk
    let zones: [Zone]
    let onDismiss: () -> Void
    let onClose: () -> Void
    
    @State private var name: String
    @State private var zone: String
    @State private var description: String
    @State private var isActive: Bool
    @State private var isSaving = false
    @State private var errorMessage: String?
    
    private let api = API.shared
    
    init(desk: Desk, zones: [Zone], onDismiss: @escaping () -> Void, onClose: @escaping () -> Void) {
        self.desk = desk
        self.zones = zones
        self.onDismiss = onDismiss
        self.onClose = onClose
        self._name = State(initialValue: desk.name)
        self._zone = State(initialValue: desk.zone)
        self._description = State(initialValue: desk.description ?? "")
        self._isActive = State(initialValue: desk.isActive)
    }
    
    private var hasChanges: Bool {
        name != desk.name ||
        zone != desk.zone ||
        description != (desk.description ?? "") ||
        isActive != desk.isActive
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
                
                Section {
                    TextField("Desk Name", text: $name)
                    
                    if zones.isEmpty {
                        TextField("Zone", text: $zone)
                            .foregroundColor(.secondary)
                    } else {
                        Picker("Zone", selection: $zone) {
                            Text("Select a zone").tag("")
                            ForEach(zones) { zoneItem in
                                Text(zoneItem.name).tag(zoneItem.name)
                            }
                        }
                    }
                    
                    TextField("Description (optional)", text: $description)
                    Toggle("Active", isOn: $isActive)
                } header: {
                    Text("Desk Details")
                } footer: {
                    if zones.isEmpty {
                        Text("No zones configured. Create zones in the Zones tab to use the picker.")
                            .foregroundColor(.orange)
                    }
                }
                
                Section {
                    HStack {
                        Text("Created")
                        Spacer()
                        Text(formatDate(desk.createdAt))
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text("Info")
                }
            }
            .navigationTitle("Edit Desk")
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
                        Task { await saveDesk() }
                    }
                    .disabled(!hasChanges || name.isEmpty || zone.isEmpty || isSaving)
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
    
    private func saveDesk() async {
        isSaving = true
        errorMessage = nil
        
        do {
            _ = try await api.updateDesk(
                id: desk.id,
                name: name != desk.name ? name : nil,
                zone: zone != desk.zone ? zone : nil,
                description: description != (desk.description ?? "") ? (description.isEmpty ? nil : description) : nil,
                isActive: isActive != desk.isActive ? isActive : nil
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
