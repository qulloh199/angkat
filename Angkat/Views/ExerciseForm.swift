import PhotosUI
import SwiftUI
import UIKit

/// Formulir tambah atau ubah gerakan buatan sendiri.
struct ExerciseForm: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var existing: Exercise?
    var onSaved: (String) -> Void

    @State private var name: String
    @State private var alias: String
    @State private var muscle: Muscle
    @State private var equipment: Equipment
    @State private var track: Track

    init(existing: Exercise?, suggestedName: String, suggestedMuscle: Muscle?, onSaved: @escaping (String) -> Void) {
        self.existing = existing
        self.onSaved = onSaved
        _name = State(initialValue: existing?.name ?? suggestedName)
        _alias = State(initialValue: existing?.alias ?? "")
        _muscle = State(initialValue: existing?.muscle ?? suggestedMuscle ?? .chest)
        _equipment = State(initialValue: existing?.equipment ?? .machine)
        _track = State(initialValue: existing?.track ?? .weight)
    }

    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isTaken: Bool { store.nameTaken(cleanName, except: existing?.id) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nama alat atau gerakan", text: $name)
                    TextField("Kata kunci lain (opsional)", text: $alias)
                } footer: {
                    if isTaken { Text("Nama ini sudah ada di daftar.") }
                }
                Section {
                    Picker("Otot utama", selection: $muscle) {
                        ForEach(Muscle.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("Jenis alat", selection: $equipment) {
                        ForEach(Equipment.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("Yang dicatat", selection: $track) {
                        ForEach(Track.allCases) { Text($0.label).tag($0) }
                    }
                    .disabled(hasSets)
                } footer: {
                    if hasSets { Text("Cara mencatat tidak bisa diganti karena sudah ada set yang tersimpan.") }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle(existing == nil ? "Gerakan baru" : "Ubah gerakan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Batal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Simpan") { save() }
                        .disabled(cleanName.isEmpty || isTaken)
                }
            }
        }
    }

    private var hasSets: Bool {
        guard let existing else { return false }
        return !store.sets(existing.id).isEmpty
    }

    private func save() {
        let id = existing?.id ?? "sendiri-\(UUID().uuidString.lowercased())"
        store.saveCustom(Exercise(id: id, name: cleanName, alias: alias, muscle: muscle,
                                  equipment: equipment, track: track, isCustom: true))
        dismiss()
        onSaved(id)
    }
}

/// Foto alat, supaya mudah dikenali di gym.
struct PhotoButton: View {
    @Environment(Store.self) private var store
    var exercise: Exercise
    @State private var picked: PhotosPickerItem?

    private var hasPhoto: Bool { store.photo(exercise.id) != nil }

    var body: some View {
        VStack(spacing: 6) {
            PhotosPicker(selection: $picked, matching: .images) {
                ExerciseIcon(exercise: exercise, size: 92)
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "photo.badge.plus")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Theme.iron)
                            .padding(6)
                            .background(Theme.pin, in: Circle())
                            .padding(5)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(hasPhoto ? "Ganti foto alat" : "Tambah foto alat")
            if hasPhoto {
                Button("Hapus foto") { store.setPhoto(nil, for: exercise.id) }
                    .font(.caption)
            }
        }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            Task { @MainActor in
                if let data = try? await item.loadTransferable(type: Data.self),
                   let jpeg = PhotoButton.shrink(data) {
                    store.setPhoto(jpeg, for: exercise.id)
                } else {
                    store.alertMessage = "Foto itu tidak bisa dibuka. Coba pilih foto lain."
                }
                picked = nil
            }
        }
    }

    private static func shrink(_ data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let longest = max(image.size.width, image.size.height)
        guard longest > 0 else { return nil }
        let scale = min(600 / longest, 1)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let small = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return small.jpegData(compressionQuality: 0.8)
    }
}
