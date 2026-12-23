import SwiftUI

struct LibraryView: View {
    @Environment(Store.self) private var store
    @State private var query = ""
    @State private var muscle: Muscle?
    @State private var equipment: Equipment?
    @State private var onlyFavorites = false
    @State private var onlyLogged = false
    @State private var form: FormRequest?
    @State private var path: [String] = ProcessInfo.processInfo.environment["UJI"].map { [$0] } ?? []

    private struct FormRequest: Identifiable {
        let id = UUID()
        var name: String
    }

    private var isFiltering: Bool {
        !query.isEmpty || muscle != nil || equipment != nil || onlyFavorites || onlyLogged
    }

    private var results: [Exercise] {
        store.exercises.filter { exercise in
            if let muscle, exercise.muscle != muscle { return false }
            if let equipment, exercise.equipment != equipment { return false }
            if onlyFavorites && !store.meta(exercise.id).favorite { return false }
            if onlyLogged && store.sets(exercise.id).isEmpty { return false }
            return exercise.matches(query)
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                filterBar
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                sections
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Alat & gerakan")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Cari alat, gerakan, atau otot")
            .autocorrectionDisabled()
            .toolbar { toolbar }
            .navigationDestination(for: String.self) { id in
                ExerciseDetailView(exerciseID: id)
            }
            .sheet(item: $form) { request in
                ExerciseForm(existing: nil, suggestedName: request.name, suggestedMuscle: muscle) { id in
                    query = ""
                    path = [id]
                }
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Menu {
                Picker("Jenis alat", selection: $equipment) {
                    Text("Semua alat").tag(Equipment?.none)
                    ForEach(Equipment.allCases) { item in
                        Label(item.label, systemImage: item.symbol).tag(Equipment?.some(item))
                    }
                }
            } label: {
                Image(systemName: equipment == nil
                      ? "line.3.horizontal.decrease.circle"
                      : "line.3.horizontal.decrease.circle.fill")
            }
            .accessibilityLabel("Saring jenis alat")
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                form = FormRequest(name: "")
            } label: {
                Image(systemName: "plus")
            }
            .accessibilityLabel("Tambah gerakan sendiri")
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if let equipment {
                    Chip(text: "\(equipment.label)  ✕", selected: true) { self.equipment = nil }
                }
                Chip(text: "Pernah dipakai", selected: onlyLogged) { onlyLogged.toggle() }
                Chip(text: "Favorit", selected: onlyFavorites) { onlyFavorites.toggle() }
                ForEach(Muscle.allCases) { item in
                    Chip(text: item.label, selected: muscle == item) {
                        muscle = muscle == item ? nil : item
                    }
                }
            }
            .padding(.vertical, 2)
        }
    }

    @ViewBuilder
    private var sections: some View {
        if isFiltering {
            let found = results
            if !found.isEmpty {
                Section("\(found.count) gerakan") {
                    ForEach(found) { exercise in link(exercise) }
                }
            }
            if !query.isEmpty || found.isEmpty {
                addRow(found.isEmpty)
            }
        } else {
            let recent = store.recentIDs.prefix(8).compactMap { store.exercise($0) }
            if recent.isEmpty {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Belum ada catatan").font(.headline)
                        Text("Pilih alat yang sedang Anda pakai, lalu simpan beban dan repnya. Lain kali angkanya langsung terlihat di sini.")
                            .font(.subheadline)
                            .foregroundStyle(Color.secondary)
                    }
                    .padding(.vertical, 6)
                }
                .listRowBackground(Theme.card)
            } else {
                Section("Terakhir dipakai") {
                    ForEach(recent) { exercise in link(exercise) }
                }
            }
            ForEach(Muscle.allCases) { group in
                let members = store.exercises.filter { $0.muscle == group }
                Section(group.label) {
                    ForEach(members) { exercise in link(exercise) }
                }
            }
        }
    }

    private func link(_ exercise: Exercise) -> some View {
        NavigationLink(value: exercise.id) {
            ExerciseRow(exercise: exercise)
        }
        .listRowBackground(Theme.card)
        .swipeActions(edge: .leading) {
            Button {
                store.updateMeta(exercise.id) { $0.favorite.toggle() }
            } label: {
                Label("Favorit", systemImage: "star.fill")
            }
            .tint(Theme.pin)
        }
    }

    private func addRow(_ nothingFound: Bool) -> some View {
        Section {
            Button {
                form = FormRequest(name: query.trimmingCharacters(in: .whitespaces))
            } label: {
                Label(query.isEmpty ? "Tambah gerakan sendiri" : "Tambah \"\(query)\" sebagai gerakan baru",
                      systemImage: "plus.circle.fill")
            }
        } header: {
            if nothingFound { Text("Tidak ada yang cocok") }
        }
        .listRowBackground(Theme.card)
    }
}

struct ExerciseRow: View {
    @Environment(Store.self) private var store
    var exercise: Exercise

    var body: some View {
        HStack(spacing: 12) {
            ExerciseIcon(exercise: exercise)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(exercise.name).font(.body.weight(.semibold)).lineLimit(2)
                    if store.meta(exercise.id).favorite {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundStyle(Theme.pin)
                            .accessibilityLabel("Favorit")
                    }
                }
                Text("\(exercise.equipment.label) · \(exercise.muscle.label)")
                    .font(.caption)
                    .foregroundStyle(Color.secondary)
            }
            Spacer(minLength: 8)
            if let last = store.latest(exercise) {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Format.summary(last, track: exercise.track, unit: store.unit(exercise.id)))
                        .font(.score(20))
                        .lineLimit(1)
                    Text(Format.ago(last.date))
                        .font(.caption)
                        .foregroundStyle(Color.secondary)
                }
                .fixedSize()
            }
        }
        .padding(.vertical, 3)
    }
}
