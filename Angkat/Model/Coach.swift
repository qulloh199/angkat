import Foundation

/// Saran untuk latihan berikutnya.
struct Suggestion: Equatable {
    var weightKg: Double
    var reps: Int
    var text: String
    var goesUp: Bool
}

/// Logika murni: set terbaik, rekor, dan saran beban.
enum Coach {
    /// Benar bila `a` lebih baik daripada `b`.
    static func isBetter(_ a: LoggedSet, than b: LoggedSet, track: Track) -> Bool {
        let tolerance = 0.01
        switch track {
        case .weight, .bodyweight:
            if abs(a.weightKg - b.weightKg) > tolerance { return a.weightKg > b.weightKg }
            return a.reps > b.reps
        case .assisted:
            // Makin kecil bantuannya, makin kuat.
            if abs(a.weightKg - b.weightKg) > tolerance { return a.weightKg < b.weightKg }
            return a.reps > b.reps
        case .time:
            return a.seconds > b.seconds
        case .cardio:
            if a.seconds != b.seconds { return a.seconds > b.seconds }
            return a.level > b.level
        }
    }

    static func best(_ sets: [LoggedSet], track: Track) -> LoggedSet? {
        guard var top = sets.first else { return nil }
        for candidate in sets.dropFirst() where isBetter(candidate, than: top, track: track) {
            top = candidate
        }
        return top
    }

    /// ID set yang memecahkan rekor pada saat dicatat. Set pertama tidak dihitung.
    static func recordIDs(_ sets: [LoggedSet], track: Track) -> Set<UUID> {
        var result: Set<UUID> = []
        let ordered = sets.sorted { $0.date < $1.date }
        guard var top = ordered.first else { return result }
        for candidate in ordered.dropFirst() where isBetter(candidate, than: top, track: track) {
            result.insert(candidate.id)
            top = candidate
        }
        return result
    }

    static func sessions(_ sets: [LoggedSet], calendar: Calendar = .current) -> [Session] {
        let groups = Dictionary(grouping: sets) { calendar.startOfDay(for: $0.date) }
        return groups
            .map { Session(day: $0.key, sets: $0.value.sorted { $0.date < $1.date }) }
            .sorted { $0.day > $1.day }
    }

    static func suggestion(from session: [LoggedSet], track: Track, goal: Int,
                           step: Double, unit: WeightUnit) -> Suggestion? {
        guard let top = best(session, track: track) else { return nil }
        let restart = max(goal - 4, 1)

        switch track {
        case .weight, .assisted:
            let working = session.filter { abs($0.weightKg - top.weightKg) < 0.01 }
            let reachedGoal = working.allSatisfy { $0.reps >= goal }
            let shown = unit.fromKg(top.weightKg)
            if !reachedGoal {
                return Suggestion(weightKg: top.weightKg, reps: goal,
                                  text: "Tetap \(Format.number(shown)) \(unit.rawValue), kejar \(goal) rep di semua set",
                                  goesUp: false)
            }
            if track == .assisted {
                if shown <= 0 {
                    return Suggestion(weightKg: 0, reps: top.reps + 1,
                                      text: "Sudah tanpa bantuan, kejar \(top.reps + 1) rep", goesUp: true)
                }
                let next = max(shown - step, 0)
                return Suggestion(weightKg: unit.toKg(next), reps: restart,
                                  text: "Kurangi bantuan ke \(Format.number(next)) \(unit.rawValue), mulai \(restart) rep",
                                  goesUp: true)
            }
            let next = shown + step
            return Suggestion(weightKg: unit.toKg(next), reps: restart,
                              text: "Naik ke \(Format.number(next)) \(unit.rawValue), mulai \(restart) rep",
                              goesUp: true)
        case .bodyweight:
            let load = top.weightKg > 0 ? " dengan +\(Format.number(unit.fromKg(top.weightKg))) \(unit.rawValue)" : ""
            return Suggestion(weightKg: top.weightKg, reps: top.reps + 1,
                              text: "Kejar \(top.reps + 1) rep\(load)", goesUp: true)
        case .time:
            return Suggestion(weightKg: 0, reps: 0,
                              text: "Kejar \(Format.duration(top.seconds + 5))", goesUp: true)
        case .cardio:
            return nil
        }
    }
}

/// Pembagian plat per sisi untuk barbel.
struct PlateLoad: Equatable {
    var bar: Double
    var perSide: [Double]
    var leftover: Double

    static func plates(for unit: WeightUnit) -> [Double] {
        unit == .kg ? [25, 20, 15, 10, 5, 2.5, 1.25] : [45, 35, 25, 10, 5, 2.5]
    }

    static func make(total: Double, unit: WeightUnit) -> PlateLoad? {
        let bar: Double = unit == .kg ? 20 : 45
        guard total >= bar else { return nil }
        var rest = (total - bar) / 2
        var result: [Double] = []
        for plate in plates(for: unit) {
            while rest >= plate - 0.001 && result.count < 12 {
                result.append(plate)
                rest -= plate
            }
        }
        return PlateLoad(bar: bar, perSide: result, leftover: max(rest, 0))
    }
}

enum Format {
    static let locale = Locale(identifier: "id_ID")

    static func number(_ value: Double) -> String {
        let rounded = (value * 100).rounded() / 100
        if rounded == rounded.rounded() { return String(Int(rounded)) }
        var text = String(format: "%.2f", rounded)
        while text.hasSuffix("0") { text.removeLast() }
        return text.replacingOccurrences(of: ".", with: ",")
    }

    static func parse(_ text: String) -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        if cleaned.isEmpty { return 0 }
        guard let value = Double(cleaned), value.isFinite, value >= 0, value < 10_000 else { return nil }
        return value
    }

    static func duration(_ seconds: Int) -> String {
        if seconds < 60 { return "\(seconds) dtk" }
        let minutes = seconds / 60
        let rest = seconds % 60
        return rest == 0 ? "\(minutes) mnt" : "\(minutes) mnt \(rest) dtk"
    }

    static func summary(_ set: LoggedSet, track: Track, unit: WeightUnit) -> String {
        let weight = "\(number(unit.fromKg(set.weightKg))) \(unit.rawValue)"
        switch track {
        case .weight: return "\(weight) × \(set.reps)"
        case .assisted: return "−\(weight) × \(set.reps)"
        case .bodyweight: return set.weightKg > 0 ? "+\(weight) × \(set.reps)" : "\(set.reps) rep"
        case .time: return duration(set.seconds)
        case .cardio:
            return set.level > 0 ? "\(duration(set.seconds)) · level \(number(set.level))" : duration(set.seconds)
        }
    }

    static func ago(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        let from = calendar.startOfDay(for: date)
        let to = calendar.startOfDay(for: now)
        let days = calendar.dateComponents([.day], from: from, to: to).day ?? 0
        if days <= 0 { return "hari ini" }
        if days == 1 { return "kemarin" }
        if days < 14 { return "\(days) hari lalu" }
        if days < 60 { return "\(days / 7) minggu lalu" }
        if days < 365 { return "\(days / 30) bulan lalu" }
        return "\(days / 365) tahun lalu"
    }

    static func day(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "EEEE, d MMM yyyy"
        return formatter.string(from: date)
    }
}
