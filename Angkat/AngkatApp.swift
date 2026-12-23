import SwiftUI

@main
struct AngkatApp: App {
    @State private var store = Store()

    var body: some Scene {
        WindowGroup {
            Group {
                switch ProcessInfo.processInfo.environment["LAYAR"] {
                case "riwayat": HistoryView()
                case "atur": SettingsView()
                case "baru": ExerciseForm(existing: nil, suggestedName: "Mesin Gym Saya", suggestedMuscle: .back) { _ in }
                default: RootView()
                }
            }
                .environment(store)
                .environment(\.locale, Format.locale)
                .tint(Theme.tint)
        }
    }
}

struct RootView: View {
    @Environment(Store.self) private var store

    var body: some View {
        TabView {
            LibraryView()
                .tabItem { Label("Alat", systemImage: "dumbbell.fill") }
            HistoryView()
                .tabItem { Label("Riwayat", systemImage: "calendar") }
            SettingsView()
                .tabItem { Label("Pengaturan", systemImage: "gearshape.fill") }
        }
        .alert("Perhatian", isPresented: alertShown) {
            Button("Oke", role: .cancel) {}
        } message: {
            Text(store.alertMessage ?? "")
        }
    }

    private var alertShown: Binding<Bool> {
        Binding(
            get: { store.alertMessage != nil },
            set: { shown in if !shown { store.alertMessage = nil } }
        )
    }
}
