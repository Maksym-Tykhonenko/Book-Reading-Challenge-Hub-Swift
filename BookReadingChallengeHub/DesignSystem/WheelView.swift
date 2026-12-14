import SwiftUI

/// Spin wheel ported from src/components/Wheel.tsx (Canvas + rotation animation).
struct WheelView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(\.layout) private var layout

    let items: [String]
    var onResult: (String) -> Void
    var onSpinningChange: ((Bool) -> Void)? = nil
    /// Increment to trigger a spin programmatically; its landing calls `onToken` (not `onResult`).
    var spinToken: Int = 0
    var onToken: ((String) -> Void)? = nil

    @State private var rotation: Double = 0
    @State private var spinning = false
    @State private var landed: Int?

    private let palette: [Color] = [
        Color(hex: "#7023A3"), Color(hex: "#203F66"), Color(hex: "#8E1A38"), Color(hex: "#BC0B59"),
        Color(hex: "#007E60"), Color(hex: "#954206"), Color(hex: "#2544A8"), Color(hex: "#46413A"),
    ]

    private var size: CGFloat { min(layout.contentWidth - 16, layout.compact ? 260 : 320) }
    private var slice: Double { 360.0 / Double(max(1, items.count)) }

    var body: some View {
        VStack(spacing: 20) {
            RoundedRectangle(cornerRadius: 4)
                .fill(theme.colors.gold)
                .frame(width: 14, height: 18)
                .shadow(color: theme.colors.gold.opacity(0.8), radius: 10)
                .offset(y: 9)
                .zIndex(2)

            ZStack {
                wheelCanvas
                    .frame(width: size, height: size)
                    .rotationEffect(.degrees(rotation))
                centerHub
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
            .onTapGesture { spin() }
            .accessibilityLabel("Spin wheel")

            Text(statusText)
                .font(.system(size: 12))
                .foregroundStyle(theme.colors.faint)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .onChange(of: spinToken) { _, _ in spin(programmatic: true) }
    }

    private var wheelCanvas: some View {
        Canvas { ctx, canvasSize in
            let scale = canvasSize.width / 320
            ctx.scaleBy(x: scale, y: scale)
            let center = CGPoint(x: 160, y: 160)

            var bg = Path()
            bg.addEllipse(in: CGRect(x: 3, y: 3, width: 314, height: 314))
            ctx.fill(bg, with: .color(theme.colors.card))
            ctx.stroke(bg, with: .color(theme.colors.border), lineWidth: 3)

            for i in items.indices {
                let a = (Double(i) * slice - 90) * .pi / 180
                let b = (Double(i + 1) * slice - 90) * .pi / 180
                var path = Path()
                path.move(to: center)
                path.addLine(to: CGPoint(x: 160 + 148 * cos(a), y: 160 + 148 * sin(a)))
                path.addArc(center: center, radius: 148,
                            startAngle: .radians(a), endAngle: .radians(b), clockwise: false)
                path.closeSubpath()
                ctx.fill(path, with: .color(palette[i % palette.count]))
                ctx.stroke(path, with: .color(landed == i ? theme.colors.gold : theme.colors.background),
                           lineWidth: landed == i ? 4 : 1.5)
            }

            for i in items.indices {
                let angle = Double(i) * slice + slice / 2
                var label = ctx
                label.translateBy(x: 160, y: 160)
                label.rotate(by: .degrees(angle))
                let resolved = label.resolve(
                    Text(items[i])
                        .font(.system(size: items.count > 8 ? 8 : 11, weight: .bold))
                        .foregroundColor(.white)
                )
                label.draw(resolved, at: CGPoint(x: 0, y: 66 - 160), anchor: .center)
            }
        }
    }

    private var centerHub: some View {
        ZStack {
            Circle()
                .fill(Color(hex: "#28133B"))
                .overlay(Circle().strokeBorder(theme.colors.gold, lineWidth: 3))
            Text(landed != nil ? "✓" : spinning ? "•••" : "SPIN")
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(theme.colors.gold)
        }
        .frame(width: 62, height: 62)
    }

    private var statusText: String {
        if let landed { return items[landed] }
        return loc.t(spinning ? "Spinning…" : "Tap the wheel to spin")
    }

    private func spin(programmatic: Bool = false) {
        guard !spinning, !items.isEmpty else { return }
        spinning = true
        onSpinningChange?(true)
        landed = nil
        let selected = Int.random(in: 0 ..< items.count)
        let target = 360 - (Double(selected) * slice + slice / 2)
        let newRotation = (ceil(rotation / 360) * 360) + 2160 + target
        withAnimation(.easeOut(duration: 4.4)) { rotation = newRotation }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.4) {
            landed = selected
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                spinning = false
                onSpinningChange?(false)
                if programmatic { onToken?(items[selected]) } else { onResult(items[selected]) }
            }
        }
    }
}
