import SwiftUI

/// Ported from src/hooks/useResponsiveLayout.ts.
struct ResponsiveLayout {
    let width: CGFloat
    let height: CGFloat
    let wide: Bool
    let compact: Bool
    let singleColumn: Bool
    let padding: CGFloat
    let gap: CGFloat
    let contentWidth: CGFloat
    let hostHeight: CGFloat
    let timerHeight: CGFloat
    let titleSize: CGFloat

    init(size: CGSize, dynamicTypeSize: DynamicTypeSize = .large) {
        let w = size.width
        let h = size.height
        width = w
        height = h
        wide = w > h
        let isCompact = w < 375 || h < 700
        compact = isCompact
        let cWidth = min(w, 560)
        let bigType = dynamicTypeSize >= .accessibility1
        singleColumn = cWidth < 350 || bigType
        let pad: CGFloat = isCompact ? 14 : 20
        padding = pad
        gap = isCompact ? 12 : 16
        contentWidth = min(cWidth, 560) - pad * 2
        hostHeight = min(330, h * (isCompact ? 0.31 : 0.43))
        timerHeight = min(360, h * (isCompact ? 0.38 : 0.45))
        titleSize = isCompact ? 25 : 29
    }
}

private struct ResponsiveLayoutKey: EnvironmentKey {
    static let defaultValue = ResponsiveLayout(size: CGSize(width: 390, height: 844))
}

extension EnvironmentValues {
    var layout: ResponsiveLayout {
        get { self[ResponsiveLayoutKey.self] }
        set { self[ResponsiveLayoutKey.self] = newValue }
    }
}
