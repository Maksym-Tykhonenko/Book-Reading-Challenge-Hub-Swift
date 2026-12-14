import SwiftUI
import CoreGraphics

/// Minimal SVG path-data parser → SwiftUI `Path`. Supports
/// M m L l H h V v C c S s Q q T t A a Z z. Elliptical arcs are flattened to
/// line segments (fine for icon-scale strokes). Coordinates stay in the source
/// viewBox space; scale the resulting Path for display.
extension Path {
    init(svg d: String) {
        self.init()
        var scanner = SVGScanner(d)
        var current = CGPoint.zero
        var start = CGPoint.zero
        var lastCubicControl: CGPoint?
        var lastQuadControl: CGPoint?
        var lastCommand: Character = " "

        func pt(_ x: Double, _ y: Double, relative: Bool) -> CGPoint {
            relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
        }

        while let command = scanner.nextCommand() {
            let rel = command.isLowercase
            switch command.uppercased().first! {
            case "M":
                var first = true
                while let x = scanner.number(), let y = scanner.number() {
                    let p = pt(x, y, relative: rel)
                    if first { move(to: p); start = p; first = false } else { addLine(to: p) }
                    current = p
                }
            case "L":
                while let x = scanner.number(), let y = scanner.number() {
                    let p = pt(x, y, relative: rel); addLine(to: p); current = p
                }
            case "H":
                while let x = scanner.number() {
                    let p = CGPoint(x: rel ? current.x + x : x, y: current.y); addLine(to: p); current = p
                }
            case "V":
                while let y = scanner.number() {
                    let p = CGPoint(x: current.x, y: rel ? current.y + y : y); addLine(to: p); current = p
                }
            case "C":
                while let a = scanner.number(), let b = scanner.number(), let c = scanner.number(),
                      let dd = scanner.number(), let e = scanner.number(), let f = scanner.number() {
                    let c1 = pt(a, b, relative: rel), c2 = pt(c, dd, relative: rel), end = pt(e, f, relative: rel)
                    addCurve(to: end, control1: c1, control2: c2)
                    lastCubicControl = c2; current = end
                }
            case "S":
                while let c = scanner.number(), let dd = scanner.number(),
                      let e = scanner.number(), let f = scanner.number() {
                    let c2 = pt(c, dd, relative: rel), end = pt(e, f, relative: rel)
                    let c1 = (lastCommand == "C" || lastCommand == "S")
                        ? CGPoint(x: 2 * current.x - (lastCubicControl?.x ?? current.x),
                                  y: 2 * current.y - (lastCubicControl?.y ?? current.y))
                        : current
                    addCurve(to: end, control1: c1, control2: c2)
                    lastCubicControl = c2; current = end
                }
            case "Q":
                while let a = scanner.number(), let b = scanner.number(),
                      let e = scanner.number(), let f = scanner.number() {
                    let cc = pt(a, b, relative: rel), end = pt(e, f, relative: rel)
                    addQuadCurve(to: end, control: cc)
                    lastQuadControl = cc; current = end
                }
            case "T":
                while let e = scanner.number(), let f = scanner.number() {
                    let end = pt(e, f, relative: rel)
                    let cc = (lastCommand == "Q" || lastCommand == "T")
                        ? CGPoint(x: 2 * current.x - (lastQuadControl?.x ?? current.x),
                                  y: 2 * current.y - (lastQuadControl?.y ?? current.y))
                        : current
                    addQuadCurve(to: end, control: cc)
                    lastQuadControl = cc; current = end
                }
            case "A":
                while let rx = scanner.number(), let ry = scanner.number(), let rot = scanner.number(),
                      let large = scanner.number(), let sweep = scanner.number(),
                      let x = scanner.number(), let y = scanner.number() {
                    let end = pt(x, y, relative: rel)
                    appendArc(from: current, to: end, rx: rx, ry: ry,
                              rotationDeg: rot, largeArc: large != 0, sweep: sweep != 0)
                    current = end
                }
            case "Z":
                closeSubpath(); current = start
            default:
                break
            }
            lastCommand = command.uppercased().first!
        }
    }

    /// Flatten an SVG elliptical arc into line segments appended to the path.
    private mutating func appendArc(from p0: CGPoint, to p1: CGPoint, rx rxIn: Double, ry ryIn: Double,
                                    rotationDeg: Double, largeArc: Bool, sweep: Bool) {
        if p0 == p1 { return }
        var rx = abs(rxIn), ry = abs(ryIn)
        if rx == 0 || ry == 0 { addLine(to: p1); return }

        let phi = rotationDeg * .pi / 180
        let cosPhi = cos(phi), sinPhi = sin(phi)
        let dx = (Double(p0.x) - Double(p1.x)) / 2
        let dy = (Double(p0.y) - Double(p1.y)) / 2
        let x1p = cosPhi * dx + sinPhi * dy
        let y1p = -sinPhi * dx + cosPhi * dy

        // Scale radii up if they're too small to span the chord.
        let lambda = (x1p * x1p) / (rx * rx) + (y1p * y1p) / (ry * ry)
        if lambda > 1 { let s = sqrt(lambda); rx *= s; ry *= s }

        let sign: Double = largeArc != sweep ? 1 : -1
        let num = max(0, rx * rx * ry * ry - rx * rx * y1p * y1p - ry * ry * x1p * x1p)
        let den = rx * rx * y1p * y1p + ry * ry * x1p * x1p
        let coef = sign * sqrt(den == 0 ? 0 : num / den)
        let cxp = coef * rx * y1p / ry
        let cyp = -coef * ry * x1p / rx
        let cx = cosPhi * cxp - sinPhi * cyp + (Double(p0.x) + Double(p1.x)) / 2
        let cy = sinPhi * cxp + cosPhi * cyp + (Double(p0.y) + Double(p1.y)) / 2

        func angle(_ ux: Double, _ uy: Double, _ vx: Double, _ vy: Double) -> Double {
            let dot = ux * vx + uy * vy
            let len = sqrt((ux * ux + uy * uy) * (vx * vx + vy * vy))
            var a = acos(min(1, max(-1, dot / len)))
            if ux * vy - uy * vx < 0 { a = -a }
            return a
        }
        let theta1 = angle(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry)
        var delta = angle((x1p - cxp) / rx, (y1p - cyp) / ry, (-x1p - cxp) / rx, (-y1p - cyp) / ry)
        if !sweep && delta > 0 { delta -= 2 * .pi }
        if sweep && delta < 0 { delta += 2 * .pi }

        let steps = max(2, Int(abs(delta) / (.pi / 30)))
        for i in 1 ... steps {
            let theta = theta1 + delta * Double(i) / Double(steps)
            let ex = cosPhi * rx * cos(theta) - sinPhi * ry * sin(theta) + cx
            let ey = sinPhi * rx * cos(theta) + cosPhi * ry * sin(theta) + cy
            addLine(to: CGPoint(x: ex, y: ey))
        }
    }
}

/// Tokenizing scanner for SVG path-data numbers and command letters.
private struct SVGScanner {
    private let chars: [Character]
    private var index = 0
    private static let commands = Set("MmLlHhVvCcSsQqTtAaZz")

    init(_ string: String) { chars = Array(string) }

    private mutating func skipSeparators() {
        while index < chars.count {
            let c = chars[index]
            if c == " " || c == "," || c == "\n" || c == "\t" || c == "\r" { index += 1 } else { break }
        }
    }

    mutating func nextCommand() -> Character? {
        skipSeparators()
        guard index < chars.count, SVGScanner.commands.contains(chars[index]) else { return nil }
        let c = chars[index]; index += 1; return c
    }

    mutating func number() -> Double? {
        skipSeparators()
        guard index < chars.count else { return nil }
        var s = ""
        if chars[index] == "+" || chars[index] == "-" { s.append(chars[index]); index += 1 }
        var seenDot = false
        while index < chars.count {
            let c = chars[index]
            if c.isNumber { s.append(c); index += 1 }
            else if c == "." && !seenDot { seenDot = true; s.append(c); index += 1 }
            else if c == "e" || c == "E" {
                s.append(c); index += 1
                if index < chars.count, chars[index] == "+" || chars[index] == "-" { s.append(chars[index]); index += 1 }
            } else { break }
        }
        return Double(s)
    }
}
