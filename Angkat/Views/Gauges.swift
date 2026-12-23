import SwiftUI

/// Tumpukan beban mesin: lempeng di atas pin terangkat, persis seperti di alatnya.
struct StackGauge: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var value: Double
    var step: Double
    var target: Double?
    @State private var lifted = false

    private struct Slab: Identifiable {
        var id: Int
        var weight: Double
    }

    private var slabs: [Slab] {
        guard step > 0 else { return [] }
        return (-3...4)
            .map { Slab(id: $0, weight: value + Double($0) * step) }
            .filter { $0.weight > 0 }
    }

    var body: some View {
        VStack(spacing: 3) {
            ForEach(slabs) { slab in
                row(slab)
                    .offset(y: slab.id <= 0 && lifted ? -9 : 0)
            }
        }
        .padding(.top, 9)
        .onAppear {
            if reduceMotion {
                lifted = true
            } else {
                withAnimation(.spring(response: 0.55, dampingFraction: 0.65).delay(0.25)) { lifted = true }
            }
        }
        .accessibilityHidden(true)
    }

    private func row(_ slab: Slab) -> some View {
        let pinned = slab.id == 0
        let isTarget = target.map { abs($0 - slab.weight) < 0.01 } ?? false
        return HStack(spacing: 0) {
            Text(Format.number(slab.weight))
                .font(.score(14, weight: .bold))
                .foregroundStyle(slab.id <= 0 ? Theme.iron : Theme.steelLight)
                .frame(width: 74, height: 20)
                .background(slab.id <= 0 ? Theme.steelLight : Theme.steel.opacity(0.28),
                            in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                .overlay {
                    if isTarget && !pinned {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .strokeBorder(Theme.pin, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                    }
                }
            ZStack(alignment: .leading) {
                if pinned {
                    HStack(spacing: 0) {
                        Rectangle().fill(Theme.pin).frame(width: 9, height: 5)
                        Circle().fill(Theme.pin).frame(width: 15, height: 15)
                    }
                }
            }
            .frame(width: 26, height: 20, alignment: .leading)
        }
    }
}

/// Susunan plat pada satu sisi barbel.
struct PlateGauge: View {
    var load: PlateLoad
    var unit: WeightUnit

    var body: some View {
        VStack(alignment: .trailing, spacing: 8) {
            HStack(spacing: 2) {
                Rectangle().fill(Theme.steel).frame(width: 16, height: 8)
                Rectangle().fill(Theme.steelLight).frame(width: 5, height: 24)
                ForEach(Array(load.perSide.enumerated()), id: \.offset) { item in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(color(item.element))
                        .frame(width: load.perSide.count > 5 ? 8 : 13, height: height(item.element))
                }
                Rectangle().fill(Theme.steel).frame(width: 20, height: 12)
            }
            .frame(height: 96)
            Text(caption)
                .font(.caption)
                .foregroundStyle(Theme.steelLight)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(caption)
    }

    private var caption: String {
        let bar = "bar \(Format.number(load.bar)) \(unit.rawValue)"
        if load.perSide.isEmpty { return "Hanya \(bar)" }
        let plates = load.perSide.map { Format.number($0) }.joined(separator: " + ")
        return "\(plates) per sisi, \(bar)"
    }

    private func index(_ plate: Double) -> Int {
        PlateLoad.plates(for: unit).firstIndex(of: plate) ?? 0
    }

    private func color(_ plate: Double) -> Color {
        Theme.plates[min(index(plate), Theme.plates.count - 1)]
    }

    private func height(_ plate: Double) -> CGFloat {
        let heights: [CGFloat] = [96, 96, 82, 68, 52, 42, 34]
        return heights[min(index(plate), heights.count - 1)]
    }
}
