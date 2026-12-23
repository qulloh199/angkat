import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(Store.self) private var store
    @State private var exporting = false
    @State private var importing = false
    @State private var document: BackupDocument?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Satuan umum", selection: unitBinding) {
                        ForEach(WeightUnit.allCases) { Text($0.rawValue).tag($0) }
                    }
                    Stepper("Target \(store.data.repGoal) rep per set", value: goalBinding, in: 5...30)
                } header: {
                    Text("Latihan")
                } footer: {
                    Text("Bila semua set di beban terberat mencapai target, aplikasi menyarankan naik beban. Satuan bisa dibedakan per alat lewat menu di halaman alat.")
                }
                Section {
                    Button("Simpan cadangan") { export() }
                    Button("Pulihkan dari cadangan") { importing = true }
                } header: {
                    Text("Cadangan")
                } footer: {
                    Text("Catatan hanya ada di iPhone ini dan hilang bila aplikasi dihapus. Memulihkan cadangan menambah set yang belum ada, tanpa menghapus yang sudah tercatat.")
                }
                Section("Isi aplikasi") {
                    LabeledContent("Gerakan", value: "\(store.exercises.count)")
                    LabeledContent("Buatan sendiri", value: "\(store.data.customs.count)")
                    LabeledContent("Set tercatat", value: "\(store.data.sets.count)")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Pengaturan")
            .fileExporter(isPresented: $exporting, document: document, contentType: .json,
                          defaultFilename: "Cadangan Angkat") { result in
                if case .failure(let error) = result {
                    store.alertMessage = "Cadangan belum tersimpan: \(error.localizedDescription)"
                }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                restore(result)
            }
        }
    }

    private var unitBinding: Binding<WeightUnit> {
        Binding(get: { store.data.unit }, set: { store.setDefaultUnit($0) })
    }

    private var goalBinding: Binding<Int> {
        Binding(get: { store.data.repGoal }, set: { store.setRepGoal($0) })
    }

    private func export() {
        do {
            document = BackupDocument(content: try store.makeBackup())
            exporting = true
        } catch {
            store.alertMessage = "Cadangan gagal dibuat: \(error.localizedDescription)"
        }
    }

    private func restore(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let count = try store.restore(Data(contentsOf: url))
            store.alertMessage = count == 0
                ? "Semua set di cadangan sudah ada di sini." : "\(count) set dipulihkan."
        } catch {
            store.alertMessage = "Berkas itu bukan cadangan Angkat yang bisa dibaca."
        }
    }
}

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var content: Data

    init(content: Data) { self.content = content }

    init(configuration: ReadConfiguration) throws {
        content = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: content)
    }
}
