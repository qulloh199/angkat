import SwiftUI
import UIKit

/// Warna diambil dari ruang gym: besi, baja, pin kuning, dan plat olimpik.
enum Theme {
    static let background = dynamic(light: 0xE9ECEF, dark: 0x0D0F11)
    static let card = dynamic(light: 0xFFFFFF, dark: 0x1A1E22)
    static let well = dynamic(light: 0xEEF1F3, dark: 0x262B31)
    static let tint = dynamic(light: 0x1D2329, dark: 0xFFC21A)

    static let iron = Color(hex: 0x1D2329)
    static let ironDeep = Color(hex: 0x12161A)
    static let steel = Color(hex: 0x8E99A3)
    static let steelLight = Color(hex: 0xC9D1D8)
    static let pin = Color(hex: 0xFFC21A)

    static let plates: [Color] = [
        Color(hex: 0xD9352B), Color(hex: 0x2A6BD4), Color(hex: 0xF2B90F), Color(hex: 0x23A05A),
        Color(hex: 0xF4F6F7), Color(hex: 0x59636D), Color(hex: 0x8E99A3),
    ]

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
        })
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

extension Font {
    /// Angka besar bergaya papan skor.
    static func score(_ size: CGFloat, weight: Font.Weight = .heavy) -> Font {
        Font.system(size: size, weight: weight).width(.compressed).monospacedDigit()
    }
}

struct Card<Content: View>: View {
    var title: String?
    @ViewBuilder var content: Content

    init(_ title: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title {
                Text(title).font(.headline)
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct Chip: View {
    var text: String
    var selected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .padding(.horizontal, 14)
                .frame(minHeight: 38)
                .background(selected ? Theme.pin : Theme.card, in: Capsule())
                .foregroundStyle(selected ? Theme.iron : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(Theme.iron)
            .background(Theme.pin, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.35)
    }
}

/// Foto alat bila ada, kalau tidak simbol jenis alat.
struct ExerciseIcon: View {
    @Environment(Store.self) private var store
    var exercise: Exercise
    var size: CGFloat = 44

    var body: some View {
        Group {
            if let data = store.photo(exercise.id), let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Image(systemName: exercise.equipment.symbol)
                    .font(.system(size: size * 0.4, weight: .semibold))
                    .foregroundStyle(Color.secondary)
            }
        }
        .frame(width: size, height: size)
        .background(Theme.well)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.25, style: .continuous))
        .accessibilityHidden(true)
    }
}

enum Keyboard {
    @MainActor static func dismiss() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
