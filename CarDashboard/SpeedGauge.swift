import SwiftUI

/// Speedometer drawn in the design's 500×362 coordinate space, scaled by `u`.
struct SpeedGauge: View {
    let speed: Double
    let limit: Int
    let accent: Color
    let u: CGFloat

    static let maxSpeed: Double = 180
    private let center = CGPoint(x: 262, y: 181)
    private let radius: CGFloat = 146

    private var fraction: Double { min(max(speed / Self.maxSpeed, 0), 1) }
    private var overLimit: Bool { speed.rounded() > Double(limit) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                context.scaleBy(x: u, y: u)
                drawTicks(in: &context)
            }
            .frame(width: 500 * u, height: 362 * u)

            arc(to: 0.75, color: Theme.track)
            arc(to: 0.75 * fraction, color: overLimit ? Theme.danger : accent)
                .animation(.easeOut(duration: 0.6), value: fraction)
                .animation(.easeInOut(duration: 0.3), value: overLimit)

            limitMarker
                .animation(.easeInOut(duration: 0.3), value: limit)
        }
        .frame(width: 500 * u, height: 362 * u)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Velocímetro: \(Int(speed.rounded())) kilómetros por hora, límite \(limit)")
    }

    private func arc(to end: Double, color: Color) -> some View {
        Circle()
            .trim(from: 0, to: end)
            .stroke(color, style: StrokeStyle(lineWidth: 12 * u, lineCap: .round))
            .rotationEffect(.degrees(135))
            .frame(width: radius * 2 * u, height: radius * 2 * u)
            .position(x: center.x * u, y: center.y * u)
    }

    private var limitMarker: some View {
        let angle = Angle.degrees(135 + 270 * Double(limit) / Self.maxSpeed)
        return Capsule()
            .fill(Theme.text)
            .frame(width: 26 * u, height: 4 * u)
            // Capsule centred on radius 147 (spans 134…160), then rotated about the gauge centre.
            .offset(x: 147 * u)
            .rotationEffect(angle)
            .position(x: center.x * u, y: center.y * u)
    }

    private func point(_ degrees: Double, _ r: CGFloat) -> CGPoint {
        let a = degrees * .pi / 180
        return CGPoint(x: center.x + r * CGFloat(cos(a)), y: center.y + r * CGFloat(sin(a)))
    }

    private func drawTicks(in context: inout GraphicsContext) {
        for i in 0...18 {
            let major = i % 3 == 0
            let angle = 135 + 15 * Double(i)
            var path = Path()
            path.move(to: point(angle, major ? 124 : 130))
            path.addLine(to: point(angle, 140))
            context.stroke(path, with: .color(major ? Theme.majorTick : Theme.minorTick), lineWidth: major ? 2.5 : 1.5)

            if major {
                let label = Text("\(i * 10)")
                    .font(AppFont.body(15))
                    .foregroundColor(Theme.muted)
                context.draw(label, at: point(angle, 106), anchor: .center)
            }
        }
    }
}

/// Horizontal bar centred on zero; fills right when accelerating, left when braking.
struct AccelerationBar: View {
    let acceleration: Double
    let accent: Color
    let u: CGFloat

    private let fullScale = 3.0 // m/s² at the end of the bar

    var body: some View {
        let width: CGFloat = 140 * u
        let fraction = CGFloat(min(abs(acceleration) / fullScale, 1))
        let fill = width / 2 * fraction
        VStack(spacing: 8 * u) {
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.track)
                UnevenRoundedRectangle(
                    topLeadingRadius: acceleration < 0 ? 3 * u : 0,
                    bottomLeadingRadius: acceleration < 0 ? 3 * u : 0,
                    bottomTrailingRadius: acceleration < 0 ? 0 : 3 * u,
                    topTrailingRadius: acceleration < 0 ? 0 : 3 * u
                )
                .fill(acceleration < 0 ? Theme.danger : accent)
                .frame(width: fill, height: 6 * u)
                .offset(x: acceleration < 0 ? width / 2 - fill : width / 2)
                Rectangle()
                    .fill(Theme.text)
                    .frame(width: 2 * u, height: 14 * u)
                    .offset(x: width / 2 - 1 * u)
            }
            .frame(width: width, height: 6 * u)
            .animation(.easeOut(duration: 0.4), value: fraction)

            (Text("Aceleración ").foregroundColor(Theme.muted)
                + Text("\(Format.signedDecimal(acceleration, digits: 1)) m/s²")
                    .font(AppFont.body(14 * u, semibold: true))
                    .foregroundColor(Theme.text))
                .font(AppFont.body(14 * u))
                .lineLimit(1)
                .fixedSize()
        }
        .accessibilityElement(children: .combine)
    }
}

/// Small compass showing the direction of travel.
struct HeadingView: View {
    let heading: Double?
    let accent: Color
    let u: CGFloat

    var body: some View {
        HStack(spacing: 10 * u) {
            ZStack {
                Circle()
                    .stroke(Theme.border, lineWidth: 2 * u)
                    .frame(width: 40 * u, height: 40 * u)
                if let heading {
                    ArrowShape()
                        .fill(accent)
                        .frame(width: 12 * u, height: 19 * u)
                        .offset(y: -0.5 * u)
                        .rotationEffect(.degrees(heading))
                        .animation(.easeInOut(duration: 0.5), value: heading)
                }
            }
            .frame(width: 44 * u, height: 44 * u)

            VStack(alignment: .leading, spacing: 0) {
                Text(heading.map(Format.cardinal) ?? "Sin rumbo")
                    .font(AppFont.body(18 * u, semibold: true))
                    .foregroundColor(Theme.text)
                Text(heading.map(Format.degrees) ?? "—")
                    .font(AppFont.body(14 * u))
                    .monospacedDigit()
                    .foregroundColor(Theme.muted)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Navigation arrow (pointing up) used by the compass and the map marker.
struct ArrowShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.79))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
