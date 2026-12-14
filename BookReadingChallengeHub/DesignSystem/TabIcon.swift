import SwiftUI

/// Stroked tab-bar glyphs ported 1:1 from the SVG paths in src/components/UI.tsx.
struct TabIcon: View {
    let name: String
    var color: Color
    var size: CGFloat = 23

    var body: some View {
        let k = size / 24
        TabIcon.path(for: name)
            .applying(CGAffineTransform(scaleX: k, y: k))
            .stroke(color, style: StrokeStyle(lineWidth: 1.6 * k, lineCap: .round, lineJoin: .round))
            .frame(width: size, height: size)
    }

    static func path(for name: String) -> Path {
        var path = Path()
        switch name {
        case "Books":
            path.addPath(Path(svg: "M12 5C9 3 5 3 2 4v16c3-1 7-1 10 1 3-2 7-2 10-1V4c-3-1-7-1-10 1Zm0 0v16"))
        case "Progress":
            path.addPath(Path(svg: "M3 3v18h18M7 16v-5m5 5V7m5 9V3"))
        case "Challenges":
            path.addRoundedRect(in: CGRect(x: 3, y: 4, width: 18, height: 13), cornerSize: CGSize(width: 3, height: 3))
            path.addPath(Path(svg: "M7 8h10M7 12h7M14 17l4 4v-4"))
        case "Sessions":
            path.addEllipse(in: CGRect(x: 3, y: 3, width: 18, height: 18))
            path.addPath(Path(svg: "M12 6v6l4 3"))
        case "Discover":
            path.addEllipse(in: CGRect(x: 3, y: 3, width: 18, height: 18))
            path.addEllipse(in: CGRect(x: 10, y: 10, width: 4, height: 4))
            path.addPath(Path(svg: "M12 3v7m0 4v7M3 12h7m4 0h7M6 6l4 4m4 4l4 4M6 18l4-4m4-4l4-4"))
        case "Calculator":
            path.addRoundedRect(in: CGRect(x: 5, y: 2, width: 14, height: 20), cornerSize: CGSize(width: 3, height: 3))
            path.addPath(Path(svg: "M8 6h8M8 11h2m4 0h2M8 15h2m4 0h2M8 18h2m4 0h2"))
        default: // Breaks — mug
            path.addPath(Path(svg: "M4 8h13v8a5 5 0 0 1-5 5H9a5 5 0 0 1-5-5V8Zm13 1h2a3 3 0 0 1 0 6h-2M6 2v3m5-3v3m5-3v3"))
        }
        return path
    }
}
