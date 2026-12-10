import SwiftUI

/// Every teaching shape as a SwiftUI `Shape`, drawn inside a square so they line up in a grid.
struct TeachingShape: Shape {
    let kind: ShapeName

    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let r = CGRect(x: rect.midX - side / 2, y: rect.midY - side / 2, width: side, height: side)
        switch kind {
        case .circle:
            return Path(ellipseIn: r.insetBy(dx: side * 0.04, dy: side * 0.04))
        case .square:
            return Path(roundedRect: r.insetBy(dx: side * 0.08, dy: side * 0.08), cornerRadius: side * 0.05)
        case .rectangle:
            let h = side * 0.56
            return Path(roundedRect: CGRect(x: r.minX, y: r.midY - h / 2, width: side, height: h), cornerRadius: side * 0.04)
        case .oval:
            let h = side * 0.64
            return Path(ellipseIn: CGRect(x: r.minX, y: r.midY - h / 2, width: side, height: h))
        case .triangle:
            var p = Path()
            p.move(to: CGPoint(x: r.midX, y: r.minY + side * 0.04))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - side * 0.08))
            p.addLine(to: CGPoint(x: r.minX, y: r.maxY - side * 0.08))
            p.closeSubpath()
            return p
        case .diamond:
            var p = Path()
            p.move(to: CGPoint(x: r.midX, y: r.minY))
            p.addLine(to: CGPoint(x: r.midX + side * 0.36, y: r.midY))
            p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.midX - side * 0.36, y: r.midY))
            p.closeSubpath()
            return p
        case .star:
            var p = Path()
            let c = CGPoint(x: r.midX, y: r.midY + side * 0.04)
            let outer = side * 0.5, inner = side * 0.21
            for i in 0..<10 {
                let radius = i.isMultiple(of: 2) ? outer : inner
                let angle = -Double.pi / 2 + Double(i) * .pi / 5
                let pt = CGPoint(x: c.x + radius * cos(angle), y: c.y + radius * sin(angle))
                i == 0 ? p.move(to: pt) : p.addLine(to: pt)
            }
            p.closeSubpath()
            return p
        case .heart:
            var p = Path()
            let w = side, h = side * 0.9
            let x = r.minX, y = r.minY + side * 0.03
            p.move(to: CGPoint(x: x + w * 0.5, y: y + h))
            // Each lobe is a half circle; the sides meet them vertically so there are no kinks.
            p.addCurve(to: CGPoint(x: x, y: y + h * 0.28),
                       control1: CGPoint(x: x + w * 0.36, y: y + h * 0.84),
                       control2: CGPoint(x: x, y: y + h * 0.6))
            p.addArc(center: CGPoint(x: x + w * 0.25, y: y + h * 0.28), radius: w * 0.25,
                     startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
            p.addArc(center: CGPoint(x: x + w * 0.75, y: y + h * 0.28), radius: w * 0.25,
                     startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
            p.addCurve(to: CGPoint(x: x + w * 0.5, y: y + h),
                       control1: CGPoint(x: x + w, y: y + h * 0.6),
                       control2: CGPoint(x: x + w * 0.64, y: y + h * 0.84))
            p.closeSubpath()
            return p
        }
    }
}

/// A filled shape with an ink outline, so white, yellow and black all stand out on any background.
struct CardArt: View {
    let card: Card

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            TeachingShape(kind: card.shape)
                .fill(card.colour.color)
                .overlay(
                    TeachingShape(kind: card.shape)
                        .stroke(Theme.ink, style: StrokeStyle(lineWidth: max(2, side * 0.035), lineJoin: .round))
                )
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

#Preview {
    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4)) {
        ForEach(ShapeName.allCases) { shape in
            CardArt(card: Card(colour: .blue, shape: shape)).padding()
        }
        ForEach(ColourName.allCases) { colour in
            CardArt(card: Card(colour: colour, shape: .circle)).padding()
        }
    }
    .padding()
}
