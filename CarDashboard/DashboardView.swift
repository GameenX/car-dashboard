import CoreLocation
import SwiftUI

struct DashboardView: View {
    @StateObject private var location = LocationService()
    @AppStorage("speedLimit") private var speedLimit = 90
    @AppStorage("showMap") private var showMap = true
    @Environment(\.scenePhase) private var scenePhase

    private let accent = Theme.accent

    var body: some View {
        GeometryReader { geo in
            // The design is drawn at 844×390; `u` scales it to the screen.
            let u = max(0.5, min(geo.size.width / 844, geo.size.height / 390))
            let padding = 14 * u
            let gap = 12 * u
            let innerWidth = geo.size.width - padding * 2
            let innerHeight = geo.size.height - padding * 2
            let gaugeWidth = showMap ? min(500 * u, innerWidth * 0.62) : innerWidth

            HStack(spacing: gap) {
                gaugePanel(u: u)
                    .frame(width: gaugeWidth, height: innerHeight)

                if showMap {
                    MapPanel(location: location, accent: accent, u: u)
                        .frame(width: max(0, innerWidth - gaugeWidth - gap), height: innerHeight)
                        .clipShape(RoundedRectangle(cornerRadius: 22 * u, style: .continuous))
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
            .padding(padding)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
        }
        .background(Theme.background.ignoresSafeArea())
        .foregroundColor(Theme.text)
        .onAppear { location.start() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { location.start() }
        }
    }

    // MARK: - Gauge panel

    private func gaugePanel(u: CGFloat) -> some View {
        ZStack {
            ZStack(alignment: .topLeading) {
                SpeedGauge(speed: location.speedKmh, limit: speedLimit, accent: accent, u: u)

                VStack(spacing: -4 * u) {
                    Text(Format.integer(location.speedKmh))
                        .font(AppFont.display(150 * u, heavy: true))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .contentTransition(.numericText(value: location.speedKmh))
                        .animation(.easeOut(duration: 0.3), value: Int(location.speedKmh.rounded()))
                    Text("km/h")
                        .font(AppFont.body(22 * u))
                        .foregroundColor(Theme.muted)
                }
                .frame(width: 240 * u)
                .position(x: 262 * u, y: 182 * u)
                .accessibilityHidden(true)

                AccelerationBar(acceleration: location.acceleration, accent: accent, u: u)
                    .position(x: 262 * u, y: 315 * u)
            }
            .frame(width: 500 * u, height: 362 * u)

            VStack(spacing: 0) {
                HStack(alignment: .top) {
                    ClockView(u: u)
                    Spacer(minLength: 0)
                    limitMenu(u: u)
                }
                Spacer(minLength: 0)
                HStack(alignment: .bottom) {
                    HeadingView(heading: location.heading, accent: accent, u: u)
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 12 * u) {
                        mapButton(u: u)
                        GPSStatusView(location: location, accent: accent, u: u)
                    }
                }
            }
        }
    }

    private func limitMenu(u: CGFloat) -> some View {
        Menu {
            Picker("Límite de la vía", selection: $speedLimit) {
                ForEach(Array(stride(from: 30, through: 150, by: 10)), id: \.self) { value in
                    Text("\(value) km/h").tag(value)
                }
            }
        } label: {
            VStack(alignment: .trailing, spacing: 4 * u) {
                Text("\(speedLimit)")
                    .font(AppFont.display(54 * u))
                    .monospacedDigit()
                    .foregroundColor(location.speedKmh.rounded() > Double(speedLimit) ? Theme.danger : Theme.text)
                Text("límite de la vía")
                    .font(AppFont.body(15 * u))
                    .foregroundColor(Theme.muted)
            }
            .contentShape(Rectangle())
        }
        .accessibilityLabel("Límite de la vía: \(speedLimit) kilómetros por hora. Toca para cambiarlo.")
    }

    private func mapButton(u: CGFloat) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.35)) { showMap.toggle() }
        } label: {
            Text(showMap ? "Ocultar mapa" : "Mostrar mapa")
                .font(AppFont.body(15 * u, semibold: true))
                .foregroundColor(Theme.text)
                .padding(.horizontal, 16 * u)
                .frame(minHeight: max(44, 44 * u))
                .background(Capsule().fill(Theme.panel))
                .overlay(Capsule().stroke(Theme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(showMap ? .isSelected : [])
    }
}

// MARK: - Clock

struct ClockView: View {
    let u: CGFloat

    var body: some View {
        TimelineView(.everyMinute) { context in
            VStack(alignment: .leading, spacing: 4 * u) {
                Text(Format.time(context.date))
                    .font(AppFont.display(54 * u))
                    .monospacedDigit()
                Text(Format.date(context.date))
                    .font(AppFont.body(15 * u))
                    .foregroundColor(Theme.muted)
            }
        }
    }
}

// MARK: - GPS status

struct GPSStatusView: View {
    @ObservedObject var location: LocationService
    let accent: Color
    let u: CGFloat

    private var status: (text: String, color: Color) {
        switch location.authorization {
        case .denied, .restricted:
            return ("Ubicación desactivada · toca para activar", Theme.danger)
        case .notDetermined:
            return ("Esperando permiso de ubicación", Theme.muted)
        default:
            break
        }
        guard let accuracy = location.accuracy else {
            return ("Buscando señal GPS…", Theme.muted)
        }
        let meters = Format.integer(accuracy)
        if accuracy <= 10 { return ("GPS preciso, ±\(meters) m", accent) }
        if accuracy <= 30 { return ("GPS aceptable, ±\(meters) m", Theme.warning) }
        return ("GPS débil, ±\(meters) m", Theme.danger)
    }

    var body: some View {
        let status = status
        HStack(spacing: 8 * u) {
            Circle()
                .fill(status.color)
                .frame(width: 8 * u, height: 8 * u)
            Text(status.text)
                .font(AppFont.body(15 * u))
                .foregroundColor(Theme.muted)
                .lineLimit(1)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if location.authorization == .denied || location.authorization == .restricted,
               let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
