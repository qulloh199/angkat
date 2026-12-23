import Foundation
import Observation

@Observable
final class Store {
    private(set) var data: AppData
    private(set) var exercises: [Exercise] = []
    private(set) var setsByExercise: [String: [LoggedSet]] = [:]
    /// Naik setiap foto berubah supaya tampilan memuat ulang.
    private(set) var photoVersion: Int = 0
    var alertMessage: String?

    @ObservationIgnored private let folder: URL
    @ObservationIgnored private var lookup: [String: Exercise] = [:]

    private var fileURL: URL { folder.appendingPathComponent("latihan.json") }
    private var photoFolder: URL { folder.appendingPathComponent("Foto", isDirectory: true) }

    init(folder: URL? = nil) {
        let base = folder ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        self.folder = base
        self.data = AppData()
        load()
        rebuild()
    }

    // MARK: Simpan dan muat

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    private func load() {
        let manager = FileManager.default
        try? manager.createDirectory(at: photoFolder, withIntermediateDirectories: true)
        guard manager.fileExists(atPath: fileURL.path) else { return }
        do {
            data = try Store.decoder.decode(AppData.self, from: Data(contentsOf: fileURL))
        } catch {
            // Jangan pernah menimpa catatan yang gagal dibaca: sisihkan dulu.
            let stamp = Int(Date().timeIntervalSince1970)
            let aside = folder.appendingPathComponent("latihan-gagal-dibaca-\(stamp).json")
            try? manager.moveItem(at: fileURL, to: aside)
            alertMessage = "Catatan lama tidak bisa dibaca. Berkasnya disimpan sebagai \(aside.lastPathComponent) di aplikasi File."
        }
    }

    private func commit() {
        rebuild()
        do {
            try Store.encoder.encode(data).write(to: fileURL, options: .atomic)
        } catch {
            alertMessage = "Catatan belum tersimpan: \(error.localizedDescription)"
        }
    }

    private func rebuild() {
        exercises = (Library.all + data.customs).sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
        lookup = Dictionary(exercises.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        setsByExercise = Dictionary(grouping: data.sets, by: { $0.exerciseID })
            .mapValues { $0.sorted { $0.date < $1.date } }
    }

    // MARK: Baca

    func exercise(_ id: String) -> Exercise? { lookup[id] }

    func sets(_ id: String) -> [LoggedSet] { setsByExercise[id] ?? [] }

    func meta(_ id: String) -> ExerciseMeta { data.meta[id] ?? ExerciseMeta() }

    func unit(_ id: String) -> WeightUnit { meta(id).unit ?? data.unit }

    func step(_ exercise: Exercise) -> Double {
        if let saved = meta(exercise.id).step { return saved }
        let metric = unit(exercise.id) == .kg
        switch exercise.equipment {
        case .machine, .cable: return metric ? 5 : 10
        case .dumbbell: return metric ? 2 : 5
        default: return metric ? 2.5 : 5
        }
    }

    /// Set terberat pada latihan paling akhir.
    func latest(_ exercise: Exercise) -> LoggedSet? {
        let all = sets(exercise.id)
        guard let last = all.last else { return nil }
        let day = all.filter { Calendar.current.isDate($0.date, inSameDayAs: last.date) }
        return Coach.best(day, track: exercise.track)
    }

    /// Gerakan yang pernah dicatat, terbaru lebih dulu.
    var recentIDs: [String] {
        setsByExercise
            .compactMap { key, value in value.last.map { (key, $0.date) } }
            .sorted { $0.1 > $1.1 }
            .map { $0.0 }
            .filter { lookup[$0] != nil }
    }

    // MARK: Ubah

    func add(_ set: LoggedSet) {
        data.sets.append(set)
        commit()
    }

    func update(_ set: LoggedSet) {
        guard let index = data.sets.firstIndex(where: { $0.id == set.id }) else { return }
        data.sets[index] = set
        commit()
    }

    func deleteSet(_ id: UUID) {
        data.sets.removeAll { $0.id == id }
        commit()
    }

    func updateMeta(_ id: String, _ change: (inout ExerciseMeta) -> Void) {
        var value = meta(id)
        change(&value)
        guard value != meta(id) else { return }
        data.meta[id] = value
        commit()
    }

    func setDefaultUnit(_ unit: WeightUnit) {
        data.unit = unit
        // Kelipatan beban berbeda antara kg dan lb, jadi kembali ke bawaan
        // untuk gerakan yang mengikuti satuan umum.
        for (key, value) in data.meta where value.unit == nil && value.step != nil {
            data.meta[key]?.step = nil
        }
        commit()
    }

    func setRepGoal(_ goal: Int) {
        data.repGoal = min(max(goal, 5), 30)
        commit()
    }

    func nameTaken(_ name: String, except id: String?) -> Bool {
        let wanted = Exercise.fold(name.trimmingCharacters(in: .whitespacesAndNewlines))
        return exercises.contains { $0.id != id && Exercise.fold($0.name) == wanted }
    }

    func saveCustom(_ exercise: Exercise) {
        if let index = data.customs.firstIndex(where: { $0.id == exercise.id }) {
            data.customs[index] = exercise
        } else {
            data.customs.append(exercise)
        }
        commit()
    }

    func deleteCustom(_ id: String) {
        data.customs.removeAll { $0.id == id }
        data.sets.removeAll { $0.exerciseID == id }
        data.meta[id] = nil
        setPhoto(nil, for: id)
        commit()
    }

    // MARK: Foto alat

    private func photoURL(_ id: String) -> URL { photoFolder.appendingPathComponent("\(id).jpg") }

    func photo(_ id: String) -> Data? {
        _ = photoVersion
        return try? Data(contentsOf: photoURL(id))
    }

    func setPhoto(_ jpeg: Data?, for id: String) {
        if let jpeg {
            do {
                try jpeg.write(to: photoURL(id), options: .atomic)
            } catch {
                alertMessage = "Foto belum tersimpan: \(error.localizedDescription)"
            }
        } else {
            try? FileManager.default.removeItem(at: photoURL(id))
        }
        photoVersion += 1
    }

    // MARK: Cadangan

    func makeBackup() throws -> Data {
        var photos: [String: Data] = [:]
        let files = (try? FileManager.default.contentsOfDirectory(at: photoFolder, includingPropertiesForKeys: nil)) ?? []
        for file in files where file.pathExtension == "jpg" {
            photos[file.deletingPathExtension().lastPathComponent] = try Data(contentsOf: file)
        }
        return try Store.encoder.encode(Backup(data: data, photos: photos))
    }

    /// Menggabungkan cadangan dengan catatan yang ada. Tidak ada set yang dihapus.
    /// Mengembalikan jumlah set yang baru masuk.
    func restore(_ raw: Data) throws -> Int {
        let backup = try Store.decoder.decode(Backup.self, from: raw)
        let known = Set(data.sets.map { $0.id })
        let fresh = backup.data.sets.filter { !known.contains($0.id) }
        data.sets.append(contentsOf: fresh)
        let knownCustoms = Set(data.customs.map { $0.id })
        data.customs.append(contentsOf: backup.data.customs.filter { !knownCustoms.contains($0.id) })
        data.meta.merge(backup.data.meta) { current, _ in current }
        let valid = Set(Library.all.map { $0.id } + data.customs.map { $0.id })
        for (id, jpeg) in backup.photos where valid.contains(id) && photo(id) == nil {
            setPhoto(jpeg, for: id)
        }
        commit()
        return fresh.count
    }
}
