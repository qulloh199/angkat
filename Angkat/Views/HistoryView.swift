import SwiftUI

struct HistoryView: View {
    @Environment(Store.self) private var store

    var body: some View {
        let days = Coach.sessions(store.data.sets)
        NavigationStack {
            Group {
                if days.isEmpty {
                    ContentUnavailableView("Belum ada latihan", systemImage: "calendar",
                                           description: Text("Set yang Anda simpan akan terkumpul di sini per hari."))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        Section {
                            WeekStrip(trained: Set(days.map { $0.day }))
                        }
                        .listRowBackground(Theme.card)
                        ForEach(days) { day in
                            Section(Format.day(day.day)) {
                                ForEach(groups(day)) { group in
                                    NavigationLink(value: group.exercise.id) { row(group) }
                                }
                            }
                            .listRowBackground(Theme.card)
                        }
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(Theme.background)
            .navigationTitle("Riwayat")
            .navigationDestination(for: String.self) { id in
                ExerciseDetailView(exerciseID: id)
            }
        }
    }

    private struct DayGroup: Identifiable {
        var exercise: Exercise
        var sets: [LoggedSet]
        var id: String { exercise.id }
    }

    /// Gerakan hari itu, sesuai urutan latihan.
    private func groups(_ day: Session) -> [DayGroup] {
        var order: [String] = []
        for set in day.sets where !order.contains(set.exerciseID) { order.append(set.exerciseID) }
        return order.compactMap { id in
            guard let exercise = store.exercise(id) else { return nil }
            return DayGroup(exercise: exercise, sets: day.sets.filter { $0.exerciseID == id })
        }
    }

    private func row(_ group: DayGroup) -> some View {
        let unit = store.unit(group.exercise.id)
        let lines = group.sets.map { Format.summary($0, track: group.exercise.track, unit: unit) }
        return VStack(alignment: .leading, spacing: 4) {
            Text(group.exercise.name).font(.body.weight(.semibold))
            Text(lines.joined(separator: ",  "))
                .font(.score(17, weight: .semibold))
                .foregroundStyle(Color.secondary)
        }
        .padding(.vertical, 3)
    }
}

/// Tujuh hari terakhir, terisi bila ada latihan.
struct WeekStrip: View {
    var trained: Set<Date>

    private var days: [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<7).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
    }

    private func isTrained(_ day: Date) -> Bool { trained.contains(day) }

    private var count: Int { days.filter { isTrained($0) }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(count) dari 7 hari terakhir latihan").font(.headline)
            HStack(spacing: 6) {
                ForEach(days, id: \.self) { day in
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(isTrained(day) ? Theme.pin : Theme.well)
                            .frame(height: 30)
                        Text(day, format: .dateTime.weekday(.abbreviated))
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)
        }
        .padding(.vertical, 6)
    }
}
