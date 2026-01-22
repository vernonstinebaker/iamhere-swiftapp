import SwiftUI

struct AdminZonesView: View {
    @State private var zones: [Zone] = []
    @State private var isLoading = true
    @State private var showAddSheet = false
    @State private var showDeleteConfirm = false
    @State private var newZone = NewZone()
    @State private var selectedZone: Zone?
    @State private var zoneToDelete: Zone?
    @State private var errorMessage: String?
    @State private var searchText: String = ""
    
    private let api = API.shared
    
    private var filteredZones: [Zone] {
        if searchText.isEmpty {
            return zones
        }
        let query = searchText.lowercased()
        return zones.filter { zone in
            zone.name.lowercased().contains(query) ||
            (zone.description?.lowercased().contains(query) ?? false)
        }
    }
    
    var body: some View {
        Group {
            if isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.5)
                    Text("Loading zones...")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if zones.isEmpty {
                ContentUnavailableView(
                    "No Zones",
                    systemImage: "map",
                    description: Text("No zones have been configured yet")
                )
            } else if filteredZones.isEmpty {
                ContentUnavailableView(
                    "No Results",
                    systemImage: "magnifyingglass",
                    description: Text("No zones match \"\(searchText)\"")
                )
            } else {
                List {
                    ForEach(filteredZones) { zone in
                        ZoneRow(zone: zone)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedZone = zone
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    zoneToDelete = zone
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
        .navigationTitle("Zones")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.large)
        #endif
        .searchable(text: $searchText, prompt: "Search zones")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showAddSheet = true
                    newZone = NewZone()
                } label: {
                    Label("Add Zone", systemImage: "plus.circle.fill")
                }
                .tint(.blue)
            }
        }
        .refreshable {
            await loadZones()
        }
        .task {
            await loadZones()
        }
        .sheet(isPresented: $showAddSheet) {
            AddZoneSheet(zone: $newZone, isPresented: $showAddSheet) {
                Task { await loadZones() }
            }
        }
        .sheet(item: $selectedZone) { zone in
            EditZoneSheet(zone: zone, onDismiss: {
                Task { await loadZones() }
            }) {
                selectedZone = nil
            }
        }
        .alert("Delete Zone", isPresented: $showDeleteConfirm, presenting: zoneToDelete) { zone in
            Button("Delete", role: .destructive) {
                Task { await deleteZone(zone.id) }
            }
            Button("Cancel", role: .cancel) {}
        } message: { zone in
            Text("Are you sure you want to delete \"\(zone.name)\"? Desks in this zone will keep their zone name.")
        }
    }
    
    private func loadZones() async {
        isLoading = true
        do {
            let loadedZones = try await api.getZones()
            await MainActor.run {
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
    
    private func deleteZone(_ zoneId: String) async {
        do {
            _ = try await api.deleteZone(id: zoneId)
            await loadZones()
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
            }
        }
    }
}

// MARK: - Zone Row

struct ZoneRow: View {
    let zone: Zone
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(
                        LinearGradient(
                            colors: zone.isActive ? [.orange, .yellow] : [.gray, .gray.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 50, height: 50)
                
                Image(systemName: "mappin.and.ellipse")
                    .font(.title2)
                    .foregroundColor(.white)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(zone.name)
                        .font(.headline)
                    
                    if !zone.isActive {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundColor(.orange)
                            .font(.caption)
                    }
                }
                
                HStack(spacing: 8) {
                    // Status Badge
                    Text(zone.isActive ? "Active" : "Inactive")
                        .font(.caption.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(zone.isActive ? Color.green.opacity(0.15) : Color.red.opacity(0.15))
                        )
                        .foregroundColor(zone.isActive ? .green : .red)
                }
                
                if let description = zone.description, !description.isEmpty {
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
        .opacity(zone.isActive ? 1.0 : 0.7)
    }
}

// MARK: - New Zone Model

struct NewZone {
    var name: String = ""
    var description: String = ""
    var isActive: Bool = true
}

// MARK: - Add Zone Sheet

struct AddZoneSheet: View {
    @Binding var zone: NewZone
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
                    TextField("Zone Name", text: $zone.name)
                    TextField("Description (optional)", text: $zone.description)
                    Toggle("Active", isOn: $zone.isActive)
                } header: {
                    Text("Zone Details")
                }
            }
            .navigationTitle("Add Zone")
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
                        Task { await createZone() }
                    }
                    .disabled(zone.name.isEmpty || isCreating)
                    .fontWeight(.semibold)
                }
            }
        }
    }
    
    private func createZone() async {
        isCreating = true
        errorMessage = nil
        
        do {
            _ = try await api.createZone(
                name: zone.name,
                description: zone.description.isEmpty ? nil : zone.description,
                isActive: zone.isActive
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

// MARK: - Edit Zone Sheet

struct EditZoneSheet: View {
    let zone: Zone
    let onDismiss: () -> Void
    let onClose: () -> Void
    
    @State private var name: String
    @State private var description: String
    @State private var isActive: Bool
    @State private var isSaving = false
    @State private var errorMessage: String?
    
    private let api = API.shared
    
    init(zone: Zone, onDismiss: @escaping () -> Void, onClose: @escaping () -> Void) {
        self.zone = zone
        self.onDismiss = onDismiss
        self.onClose = onClose
        self._name = State(initialValue: zone.name)
        self._description = State(initialValue: zone.description ?? "")
        self._isActive = State(initialValue: zone.isActive)
    }
    
    private var hasChanges: Bool {
        name != zone.name ||
        description != (zone.description ?? "") ||
        isActive != zone.isActive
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
                    TextField("Zone Name", text: $name)
                    TextField("Description (optional)", text: $description)
                    Toggle("Active", isOn: $isActive)
                } header: {
                    Text("Zone Details")
                }
                
                Section {
                    HStack {
                        Text("Created")
                        Spacer()
                        Text(formatDate(zone.createdAt))
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text("Info")
                }
            }
            .navigationTitle("Edit Zone")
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
                        Task { await saveZone() }
                    }
                    .disabled(!hasChanges || name.isEmpty || isSaving)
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
    
    private func saveZone() async {
        isSaving = true
        errorMessage = nil
        
        do {
            _ = try await api.updateZone(
                id: zone.id,
                name: name != zone.name ? name : nil,
                description: description != (zone.description ?? "") ? (description.isEmpty ? nil : description) : nil,
                isActive: isActive != zone.isActive ? isActive : nil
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
