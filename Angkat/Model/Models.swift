import Foundation

enum Muscle: String, Codable, CaseIterable, Identifiable {
    case chest, back, shoulders, biceps, triceps, forearms
    case quads, hamstrings, glutes, hips, calves, core, fullBody, cardio

    var id: String { rawValue }

    var label: String {
        switch self {
        case .chest: return "Dada"
        case .back: return "Punggung"
        case .shoulders: return "Bahu"
        case .biceps: return "Bisep"
        case .triceps: return "Trisep"
        case .forearms: return "Lengan bawah"
        case .quads: return "Paha depan"
        case .hamstrings: return "Paha belakang"
        case .glutes: return "Bokong"
        case .hips: return "Paha dalam & luar"
        case .calves: return "Betis"
        case .core: return "Perut & inti"
        case .fullBody: return "Seluruh tubuh"
        case .cardio: return "Kardio"
        }
    }
}

enum Equipment: String, Codable, CaseIterable, Identifiable {
    case machine, cable, plateLoaded, smith, barbell, dumbbell, kettlebell
    case bodyweight, band, cardio, other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .machine: return "Mesin"
        case .cable: return "Kabel"
        case .plateLoaded: return "Mesin plat"
        case .smith: return "Smith machine"
        case .barbell: return "Barbel"
        case .dumbbell: return "Dumbbell"
        case .kettlebell: return "Kettlebell"
        case .bodyweight: return "Berat badan"
        case .band: return "Resistance band"
        case .cardio: return "Mesin kardio"
        case .other: return "Lainnya"
        }
    }

    var symbol: String {
        switch self {
        case .machine: return "square.stack.3d.up.fill"
        case .cable: return "cable.connector"
        case .plateLoaded: return "smallcircle.filled.circle.fill"
        case .smith: return "arrow.up.arrow.down.square.fill"
        case .barbell: return "figure.strengthtraining.traditional"
        case .dumbbell: return "dumbbell.fill"
        case .kettlebell: return "scalemass.fill"
        case .bodyweight: return "figure.strengthtraining.functional"
        case .band: return "infinity"
        case .cardio: return "figure.run"
        case .other: return "circle.hexagongrid.fill"
        }
    }

    /// Keterangan agar angka beban selalu dicatat dengan cara yang sama.
    var weightHint: String? {
        switch self {
        case .dumbbell: return "per dumbbell"
        case .plateLoaded: return "total plat"
        case .barbell: return "bar + plat"
        case .smith: return "bar + plat"
        default: return nil
        }
    }
}

/// Apa yang dicatat untuk sebuah gerakan.
enum Track: String, Codable, CaseIterable, Identifiable {
    case weight, bodyweight, assisted, time, cardio

    var id: String { rawValue }

    var label: String {
        switch self {
        case .weight: return "Beban × rep"
        case .bodyweight: return "Rep (beban tambahan opsional)"
        case .assisted: return "Beban bantuan × rep"
        case .time: return "Durasi (detik)"
        case .cardio: return "Durasi (menit) + level"
        }
    }

    var usesReps: Bool { self == .weight || self == .bodyweight || self == .assisted }
}

enum WeightUnit: String, Codable, CaseIterable, Identifiable {
    case kg, lb

    var id: String { rawValue }
    static let kgPerLb: Double = 0.45359237

    func fromKg(_ kg: Double) -> Double {
        let value = self == .kg ? kg : kg / WeightUnit.kgPerLb
        return (value * 100).rounded() / 100
    }

    func toKg(_ value: Double) -> Double {
        self == .kg ? value : value * WeightUnit.kgPerLb
    }

    var stepOptions: [Double] {
        self == .kg ? [1, 2, 2.5, 5, 7, 10] : [2.5, 5, 10, 12.5, 15, 20]
    }
}

struct Exercise: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var alias: String
    var muscle: Muscle
    var equipment: Equipment
    var track: Track
    var isCustom: Bool

    func matches(_ query: String) -> Bool {
        let words = Exercise.fold(query).split(separator: " ")
        if words.isEmpty { return true }
        let haystack = Exercise.fold("\(name) \(alias) \(muscle.label) \(equipment.label)")
        return words.allSatisfy { haystack.contains($0) }
    }

    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .replacingOccurrences(of: "-", with: " ")
    }
}

struct LoggedSet: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var exerciseID: String
    var date: Date
    var weightKg: Double = 0
    var reps: Int = 0
    var seconds: Int = 0
    var level: Double = 0
}

struct ExerciseMeta: Codable, Hashable {
    var favorite: Bool = false
    var note: String = ""
    var unit: WeightUnit?
    var step: Double?
}

struct AppData: Codable {
    var version: Int = 1
    var customs: [Exercise] = []
    var sets: [LoggedSet] = []
    var meta: [String: ExerciseMeta] = [:]
    var unit: WeightUnit = .kg
    var repGoal: Int = 12
}

struct Backup: Codable {
    var data: AppData
    var photos: [String: Data]
}

struct Session: Identifiable, Hashable {
    var day: Date
    var sets: [LoggedSet]
    var id: Date { day }
}
