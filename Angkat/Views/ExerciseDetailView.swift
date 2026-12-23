import Charts
import SwiftUI

struct ExerciseDetailView: View {
    @Environment(Store.self) private var store
    var exerciseID: String

    var body: some View {
        if let exercise = store.exercise(exerciseID) {
            DetailContent(exercise: exercise)
        } else {
            ContentUnavailableView("Gerakan sudah dihapus", systemImage: "trash")
        }
    }
}

private struct DetailContent: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    var exercise: Exercise

    @State private var draft = SetDraft()
    @State private var prepared = false
    @State private var savedCount = 0
    @State private var note = ""
    @State private var editing: LoggedSet?
    @State private var showingForm = false
    @State private var confirmingDelete = false

    private var unit: WeightUnit { store.unit(exercise.id) }
    private var step: Double { store.step(exercise) }
    private var sessions: [Session] { Coach.sessions(store.sets(exercise.id)) }
    private var today: Session? { sessions.first { Calendar.current.isDateInToday($0.day) } }
    private var previous: Session? { sessions.first { !Calendar.current.isDateInToday($0.day) } }

    /// Yang ditampilkan besar: latihan sebelum hari ini, atau hari ini bila baru mulai.
    private var reference: Session? { previous ?? today }

    private var suggestion: Suggestion? {
        guard let reference else { return nil }
        return Coach.suggestion(from: reference.sets, track: exercise.track,
                                goal: store.data.repGoal, step: step, unit: unit)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                hero
                logCard
                if sessions.count >= 2 { progressCard }
                settingsCard
                if !sessions.isEmpty { historyCard }
            }
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .defaultScrollAnchor(ProcessInfo.processInfo.environment["BAWAH"] != nil ? .bottom : .top)
        .background(Theme.background)
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
        .onAppear(perform: prepare)
        .onDisappear(perform: saveNote)
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { saveNote() }
        }
        .sheet(item: $editing) { set in
            EditSetSheet(exercise: exercise, original: set, unit: unit)
        }
        .sheet(isPresented: $showingForm) {
            ExerciseForm(existing: exercise, suggestedName: "", suggestedMuscle: nil) { _ in }
        }
        .confirmationDialog("Hapus \(exercise.name)?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Hapus gerakan dan catatannya", role: .destructive) {
                let id = exercise.id
                dismiss()
                store.deleteCustom(id)
            }
        } message: {
            Text("\(store.sets(exercise.id).count) set yang tercatat ikut terhapus dan tidak bisa dikembalikan.")
        }
        .sensoryFeedback(.success, trigger: savedCount)
    }

    // MARK: Kartu utama

    private var hero: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    if let reference, let top = Coach.best(reference.sets, track: exercise.track) {
                        Text("Terakhir, \(Format.ago(reference.day))")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Theme.steelLight)
                        heroNumbers(top)
                        if let record = Coach.best(store.sets(exercise.id), track: exercise.track) {
                            Text("Rekor \(Format.summary(record, track: exercise.track, unit: unit))")
                                .font(.subheadline)
                                .foregroundStyle(Theme.steelLight)
                                .padding(.top, 4)
                        }
                    } else {
                        Text("Belum pernah dicatat")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(Color.white)
                        Text("Simpan set pertama di bawah. Angkanya akan muncul di sini saat Anda kembali ke alat ini.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.steelLight)
                    }
                }
                Spacer(minLength: 0)
                gauge
            }
            if let suggestion { suggestionRow(suggestion) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            LinearGradient(colors: [Theme.iron, Theme.ironDeep], startPoint: .top, endPoint: .bottom),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
    }

    @ViewBuilder
    private func heroNumbers(_ top: LoggedSet) -> some View {
        let weight = Format.number(unit.fromKg(top.weightKg))
        Group {
            switch exercise.track {
            case .weight:
                bigLine(weight, unit.rawValue)
                bigLine("\(top.reps)", "rep")
            case .assisted:
                bigLine("−\(weight)", "\(unit.rawValue) bantuan")
                bigLine("\(top.reps)", "rep")
            case .bodyweight:
                bigLine("\(top.reps)", "rep")
                if top.weightKg > 0 { bigLine("+\(weight)", unit.rawValue) }
            case .time:
                bigLine("\(top.seconds)", "detik")
            case .cardio:
                bigLine(Format.number((Double(top.seconds) / 6).rounded() / 10), "menit")
                if top.level > 0 { bigLine(Format.number(top.level), "level") }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func bigLine(_ number: String, _ label: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(number)
                .font(.score(68, weight: .black))
                .foregroundStyle(Color.white)
            Text(label)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.pin)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
    }

    @ViewBuilder
    private var gauge: some View {
        if exercise.track == .weight, let reference,
           let top = Coach.best(reference.sets, track: exercise.track), top.weightKg > 0 {
            let shown = unit.fromKg(top.weightKg)
            if exercise.equipment == .machine || exercise.equipment == .cable {
                StackGauge(value: shown, step: step,
                           target: suggestion.map { unit.fromKg($0.weightKg) })
            } else if exercise.equipment == .barbell, let load = PlateLoad.make(total: shown, unit: unit) {
                PlateGauge(load: load, unit: unit)
                    .frame(maxWidth: 150, alignment: .trailing)
            }
        }
    }

    private func suggestionRow(_ suggestion: Suggestion) -> some View {
        Button {
            apply(suggestion)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: suggestion.goesUp ? "arrow.up.right" : "equal")
                    .font(.headline)
                    .foregroundStyle(Theme.pin)
                Text(suggestion.text)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.white)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                Text("Pakai")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.pin)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityHint("Mengisi formulir set dengan saran ini")
    }

    // MARK: Catat set

    private var logCard: some View {
        Card("Catat set") {
            SetFields(exercise: exercise, unit: unit, step: step, draft: $draft)
            if exercise.track.usesReps { stepPicker }
            Button("Simpan set \((today?.sets.count ?? 0) + 1)") { save() }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!draft.isValid(exercise.track))
            if let today {
                Divider()
                todayHeader(today)
                setRows(today)
            }
        }
    }

    private var stepPicker: some View {
        HStack {
            Text("Naik turun per")
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
            Spacer()
            Picker("Naik turun per", selection: stepBinding) {
                ForEach(unit.stepOptions, id: \.self) { option in
                    Text("\(Format.number(option)) \(unit.rawValue)").tag(option)
                }
            }
            .labelsHidden()
        }
    }

    private var stepBinding: Binding<Double> {
        Binding(
            get: { step },
            set: { new in store.updateMeta(exercise.id) { $0.step = new } }
        )
    }

    private func todayHeader(_ session: Session) -> some View {
        HStack {
            Text("Hari ini").font(.subheadline.weight(.semibold))
            Spacer()
            if let last = session.sets.last, Date().timeIntervalSince(last.date) < 900 {
                HStack(spacing: 5) {
                    Image(systemName: "timer")
                    Text("Istirahat")
                    Text(last.date, style: .timer).monospacedDigit()
                }
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
            }
        }
    }

    private func setRows(_ session: Session) -> some View {
        let records = Coach.recordIDs(store.sets(exercise.id), track: exercise.track)
        return VStack(spacing: 0) {
            ForEach(Array(session.sets.enumerated()), id: \.element.id) { item in
                Button {
                    editing = item.element
                } label: {
                    HStack(spacing: 12) {
                        Text("\(item.offset + 1)")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(Color.secondary)
                            .frame(width: 22, alignment: .leading)
                        Text(Format.summary(item.element, track: exercise.track, unit: unit))
                            .font(.score(22))
                        if records.contains(item.element.id) {
                            Label("Rekor", systemImage: "trophy.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Theme.iron)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Theme.pin, in: Capsule())
                        }
                        Spacer()
                        Image(systemName: "pencil")
                            .font(.footnote)
                            .foregroundStyle(Color.secondary)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Ubah atau hapus set")
            }
        }
    }

    // MARK: Perkembangan

    private struct Point: Identifiable {
        var id: Date { date }
        var date: Date
        var value: Double
    }

    private var points: [Point] {
        let recent = Array(sessions.prefix(30).reversed())
        let weighted = recent.contains { session in session.sets.contains { $0.weightKg > 0 } }
        return recent.compactMap { session in
            guard let top = Coach.best(session.sets, track: exercise.track) else { return nil }
            let value: Double
            switch exercise.track {
            case .weight, .assisted: value = unit.fromKg(top.weightKg)
            case .bodyweight: value = weighted ? unit.fromKg(top.weightKg) : Double(top.reps)
            case .time: value = Double(top.seconds)
            case .cardio: value = Double(top.seconds) / 60
            }
            return Point(date: session.day, value: value)
        }
    }

    private var chartTitle: String {
        switch exercise.track {
        case .weight: return "Beban terberat (\(unit.rawValue))"
        case .assisted: return "Beban bantuan (\(unit.rawValue)), makin rendah makin kuat"
        case .bodyweight:
            return store.sets(exercise.id).contains { $0.weightKg > 0 }
                ? "Beban tambahan (\(unit.rawValue))" : "Rep terbanyak"
        case .time: return "Durasi terlama (detik)"
        case .cardio: return "Durasi terlama (menit)"
        }
    }

    private var progressCard: some View {
        Card(chartTitle) {
            Chart(points) { point in
                LineMark(x: .value("Tanggal", point.date), y: .value("Nilai", point.value))
                    .foregroundStyle(Theme.steel)
                    .lineStyle(StrokeStyle(lineWidth: 2))
                PointMark(x: .value("Tanggal", point.date), y: .value("Nilai", point.value))
                    .foregroundStyle(Theme.pin)
                    .symbolSize(60)
            }
            .chartYScale(domain: .automatic(includesZero: false))
            .frame(height: 170)
        }
    }

    // MARK: Setelan alat

    private var settingsCard: some View {
        Card("Setelan alat") {
            HStack(alignment: .top, spacing: 14) {
                PhotoButton(exercise: exercise)
                TextField("Posisi kursi, sandaran, pegangan, dan lainnya", text: $note, axis: .vertical)
                    .lineLimit(3...6)
                    .padding(12)
                    .background(Theme.well, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    // MARK: Riwayat

    private var historyCard: some View {
        Card("Riwayat") {
            ForEach(sessions.prefix(20)) { session in
                VStack(alignment: .leading, spacing: 2) {
                    Text(Format.day(session.day))
                        .font(.subheadline)
                        .foregroundStyle(Color.secondary)
                    setRows(session)
                }
            }
        }
    }

    // MARK: Menu

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button {
                store.updateMeta(exercise.id) { $0.favorite.toggle() }
            } label: {
                Image(systemName: store.meta(exercise.id).favorite ? "star.fill" : "star")
            }
            .accessibilityLabel(store.meta(exercise.id).favorite ? "Hapus dari favorit" : "Jadikan favorit")
            Menu {
                Picker("Satuan alat ini", selection: unitBinding) {
                    ForEach(WeightUnit.allCases) { item in
                        Text("Satuan \(item.rawValue)").tag(item)
                    }
                }
                if exercise.isCustom {
                    Button { showingForm = true } label: { Label("Ubah gerakan", systemImage: "pencil") }
                    Button(role: .destructive) { confirmingDelete = true } label: {
                        Label("Hapus gerakan", systemImage: "trash")
                    }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .accessibilityLabel("Pilihan lain")
        }
        KeyboardDone()
    }

    private var unitBinding: Binding<WeightUnit> {
        Binding(
            get: { unit },
            set: { new in
                let kg = unit.toKg(draft.weight)
                store.updateMeta(exercise.id) {
                    $0.unit = new
                    $0.step = nil
                }
                draft.weight = new.fromKg(kg)
            }
        )
    }

    // MARK: Aksi

    private func prepare() {
        guard !prepared else { return }
        prepared = true
        note = store.meta(exercise.id).note
        if let last = today?.sets.last {
            draft = SetDraft(last, track: exercise.track, unit: unit)
        } else if let previous, let top = Coach.best(previous.sets, track: exercise.track) {
            draft = SetDraft(top, track: exercise.track, unit: unit)
        }
    }

    private func apply(_ suggestion: Suggestion) {
        if exercise.track == .time {
            if let reference, let top = Coach.best(reference.sets, track: .time) {
                draft.seconds = Double(top.seconds + 5)
            }
        } else {
            draft.weight = unit.fromKg(suggestion.weightKg)
            draft.reps = Double(suggestion.reps)
        }
    }

    private func save() {
        Keyboard.dismiss()
        var set = LoggedSet(exerciseID: exercise.id, date: Date())
        draft.apply(to: &set, track: exercise.track, unit: unit)
        store.add(set)
        savedCount += 1
        saveNote()
    }

    private func saveNote() {
        guard store.exercise(exercise.id) != nil else { return }
        let text = note
        store.updateMeta(exercise.id) { $0.note = text }
    }
}
