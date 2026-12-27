//
//  Artwork.swift
//  Rosary
//
//  Decorative, resolution-independent artwork drawn with `Shape` and `Canvas`.
//  Every pattern is a single draw call, so it is cheap to render and scroll.
//

import SwiftUI

// MARK: - Blob

/// An organic closed shape, smoothed with a Catmull-Rom spline through
/// a handful of control points expressed in unit space.
struct Blob: Shape {
    var variant: Int = 0

    private static let variants: [[CGPoint]] = [
        // Heavy, rounded – like the cover art.
        [.init(x: 0.52, y: 0.02), .init(x: 0.86, y: 0.12), .init(x: 1.00, y: 0.46),
         .init(x: 0.90, y: 0.86), .init(x: 0.50, y: 1.00), .init(x: 0.12, y: 0.88),
         .init(x: 0.00, y: 0.52), .init(x: 0.16, y: 0.16)],
        // Tilted pebble.
        [.init(x: 0.40, y: 0.00), .init(x: 0.82, y: 0.08), .init(x: 1.00, y: 0.40),
         .init(x: 0.94, y: 0.78), .init(x: 0.58, y: 0.98), .init(x: 0.18, y: 0.92),
         .init(x: 0.00, y: 0.60), .init(x: 0.08, y: 0.20)],
        // Wide cloud – like the "To Do" header.
        [.init(x: 0.30, y: 0.02), .init(x: 0.66, y: 0.00), .init(x: 0.94, y: 0.22),
         .init(x: 1.00, y: 0.56), .init(x: 0.80, y: 0.90), .init(x: 0.40, y: 1.00),
         .init(x: 0.06, y: 0.82), .init(x: 0.00, y: 0.40)],
    ]

    func path(in rect: CGRect) -> Path {
        let unit = Self.variants[abs(variant) % Self.variants.count]
        let pts = unit.map { CGPoint(x: rect.minX + $0.x * rect.width, y: rect.minY + $0.y * rect.height) }
        let n = pts.count
        var path = Path()
        path.move(to: pts[0])
        for i in 0..<n {
            let p0 = pts[(i - 1 + n) % n], p1 = pts[i], p2 = pts[(i + 1) % n], p3 = pts[(i + 2) % n]
            let c1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
            let c2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
            path.addCurve(to: p2, control1: c1, control2: c2)
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Patterns

/// A fine grid of dots.
struct DotGrid: View {
    var spacing: CGFloat = 9
    var radius: CGFloat = 0.9
    var color: Color = .ink

    var body: some View {
        Canvas { ctx, size in
            var path = Path()
            var y = spacing / 2
            while y < size.height {
                var x = spacing / 2
                while x < size.width {
                    path.addEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
                    x += spacing
                }
                y += spacing
            }
            ctx.fill(path, with: .color(color))
        }
        .accessibilityHidden(true)
    }
}

/// Short diagonal strokes on a grid ("/ / / /").
struct Hatch: View {
    var spacing: CGFloat = 12
    var length: CGFloat = 6
    var lineWidth: CGFloat = 1
    var color: Color = .ink

    var body: some View {
        Canvas { ctx, size in
            var path = Path()
            var y = spacing / 2
            while y < size.height {
                var x = spacing / 2
                while x < size.width {
                    path.move(to: CGPoint(x: x - length / 2, y: y + length / 2))
                    path.addLine(to: CGPoint(x: x + length / 2, y: y - length / 2))
                    x += spacing
                }
                y += spacing
            }
            ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Composed artwork

enum ArtStyle: Int, CaseIterable {
    case cover, dots, cloud, hatch

    static func forIndex(_ i: Int) -> ArtStyle { allCases[abs(i) % allCases.count] }
}

/// A composed illustration: a mist circle, a texture and an ink blob.
struct EditorialArt: View {
    var style: ArtStyle = .cover

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack(alignment: .topLeading) {
                switch style {
                case .cover:
                    Circle().fill(Color.mist)
                        .frame(width: w * 1.05, height: w * 1.05)
                        .offset(x: -w * 0.42, y: h * 0.0)
                    Hatch(color: .inkSecondary.opacity(0.7))
                        .frame(width: w * 0.62, height: h * 0.62)
                        .offset(x: w * 0.1, y: h * 0.12)
                    Blob(variant: 0).fill(Color.ink)
                        .frame(width: w * 0.62, height: h * 0.7)
                        .offset(x: w * 0.5, y: h * 0.26)
                case .dots:
                    DotGrid(spacing: 10, radius: 0.8, color: .inkSecondary)
                        .frame(width: w * 0.86, height: h * 0.86)
                        .offset(x: w * 0.07, y: h * 0.07)
                case .cloud:
                    Blob(variant: 2).fill(Color.mist)
                        .frame(width: w * 1.1, height: h * 0.9)
                        .offset(x: w * 0.25, y: 0)
                    Blob(variant: 1).fill(Color.ink)
                        .frame(width: w * 0.72, height: h * 0.95)
                        .offset(x: -w * 0.12, y: 0)
                    DotGrid(spacing: 7, radius: 1, color: .paper)
                        .frame(width: w * 0.12, height: h * 0.4)
                        .offset(x: w * 0.5, y: h * 0.3)
                    DotGrid(spacing: 7, radius: 0.9, color: .inkTertiary)
                        .frame(width: w * 0.3, height: h * 0.42)
                        .offset(x: w * 0.66, y: h * 0.16)
                case .hatch:
                    Circle().fill(Color.mist)
                        .frame(width: h * 0.9, height: h * 0.9)
                        .offset(x: w * 0.45, y: h * 0.05)
                    Hatch(spacing: 10, length: 5, color: .inkSecondary.opacity(0.7))
                        .frame(width: w * 0.5, height: h * 0.7)
                        .offset(x: w * 0.08, y: h * 0.15)
                    Blob(variant: 1).fill(Color.ink)
                        .frame(width: h * 0.55, height: h * 0.55)
                        .offset(x: w * 0.25, y: h * 0.4)
                }
            }
            .frame(width: w, height: h, alignment: .topLeading)
            .clipped()
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: 20) {
        ForEach(ArtStyle.allCases, id: \.self) { style in
            EditorialArt(style: style).frame(height: 160)
        }
    }
    .padding()
}
