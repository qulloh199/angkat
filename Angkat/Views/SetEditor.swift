import SwiftUI

/// Isian sebuah set dalam satuan yang tampil di layar.
struct SetDraft: Equatable {
    var weight: Double = 0
    var reps: Double = 10
    var minutes: Double = 0
    var seconds: Double = 30
    var level: Double = 0

    init() {}

    init(_ set: LoggedSet, track: Track, unit: WeightUnit) {
        weight = unit.fromKg(set.weightKg)
        reps = Double(set.reps)
        minutes = (Double(set.seconds) / 60 * 100).rounded() / 100
        seconds = Double(set.seconds)
        level = set.level
    }

    func isValid(_ track: Track) -> Bool {
        switch track {
        case .weight: return reps >= 1 && weight > 0
        case .bodyweight, .assisted: return reps >= 1
        case .time: return seconds >= 1
        case .cardio: return minutes > 0
        }
    }

    func apply(to set: inout LoggedSet, track: Track, unit: WeightUnit) {
        set.weightKg = track.usesReps ? unit.toKg(weight) : 0
        set.reps = track.usesReps ? Int(reps) : 0
        switch track {
        case .time: set.seconds = Int(seconds)
        case .cardio: set.seconds = Int((minutes * 60).rounded())
        default: set.seconds = 0
        }
        set.level = track == .cardio ? level : 0
    }
}

struct SetFields: View {
    var exercise: Exercise
    var unit: WeightUnit
    var step: Double
    @Binding var draft: SetDraft

    private var weightTitle: String {
        switch exercise.track {
        case .assisted: return "Bantuan (\(unit.rawValue))"
        case .bodyweight: return "Beban tambahan (\(unit.rawValue))"
        default:
            if let hint = exercise.equipment.weightHint { return "Beban (\(unit.rawValue), \(hint))" }
            return "Beban (\(unit.rawValue))"
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            switch exercise.track {
            case .weight, .bodyweight, .assisted:
                NumberStepper(title: weightTitle, value: $draft.weight, step: step)
                NumberStepper(title: "Repetisi", value: $draft.reps, step: 1, whole: true)
            case .time:
                NumberStepper(title: "Durasi (detik)", value: $draft.seconds, step: 5, whole: true)
            case .cardio:
                NumberStepper(title: "Durasi (menit)", value: $draft.minutes, step: 1)
                NumberStepper(title: "Level atau kecepatan", value: $draft.level, step: 0.5)
            }
        }
    }
}

struct NumberStepper: View {
    var title: String
    @Binding var value: Double
    var step: Double
    var whole: Bool = false
    @State private var text = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
            HStack(spacing: 10) {
                button("minus", label: "Kurangi \(title)") { value = max(value - step, 0) }
                TextField("0", text: $text)
                    .keyboardType(whole ? .numberPad : .decimalPad)
                    .multilineTextAlignment(.center)
                    .font(.score(44))
                    .minimumScaleFactor(0.5)
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .background(Theme.well, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityLabel(title)
                button("plus", label: "Tambah \(title)") { value = min(value + step, 9_999) }
            }
        }
        .onAppear { text = Format.number(value) }
        .onChange(of: text) { _, new in
            // Teks langsung dibaca supaya angka yang sedang diketik ikut tersimpan.
            guard let parsed = Format.parse(new) else { return }
            value = whole ? parsed.rounded(.down) : parsed
        }
        .onChange(of: value) { _, new in
            if Format.parse(text) != new { text = Format.number(new) }
        }
        .sensoryFeedback(.selection, trigger: value)
    }

    private func button(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.title2.weight(.bold))
                .frame(width: 60, height: 60)
                .background(Theme.well, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(label)
    }
}

struct KeyboardDone: ToolbarContent {
    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .keyboard) {
            Spacer()
            Button("Selesai") { Keyboard.dismiss() }
        }
    }
}

struct EditSetSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var exercise: Exercise
    var original: LoggedSet
    @State private var draft: SetDraft
    @State private var date: Date

    init(exercise: Exercise, original: LoggedSet, unit: WeightUnit) {
        self.exercise = exercise
        self.original = original
        _draft = State(initialValue: SetDraft(original, track: exercise.track, unit: unit))
        _date = State(initialValue: original.date)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Card {
                        SetFields(exercise: exercise, unit: store.unit(exercise.id),
                                  step: store.step(exercise), draft: $draft)
                        DatePicker("Tanggal", selection: $date, in: ...Date())
                    }
                    Button("Hapus set ini", role: .destructive) {
                        store.deleteSet(original.id)
                        dismiss()
                    }
                    .frame(minHeight: 44)
                }
                .padding(16)
            }
            .background(Theme.background)
            .navigationTitle("Ubah set")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Batal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Simpan") { save() }
                        .disabled(!draft.isValid(exercise.track))
                }
                KeyboardDone()
            }
        }
    }

    private func save() {
        var changed = original
        draft.apply(to: &changed, track: exercise.track, unit: store.unit(exercise.id))
        changed.date = date
        store.update(changed)
        dismiss()
    }
}
