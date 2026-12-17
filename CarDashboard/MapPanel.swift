import CoreLocation
import MapKit
import SwiftUI

/// Map that follows the car, heading-up, with the route driven so far and trip stats.
struct MapPanel: View {
    @ObservedObject var location: LocationService
    let accent: Color
    let u: CGFloat

    @State private var camera: MapCameraPosition = .automatic
    @State private var confirmReset = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.panel

            Map(position: $camera, interactionModes: []) {
                if location.route.count > 1 {
                    MapPolyline(coordinates: location.route)
                        .stroke(accent, style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
                }
                if let coordinate = location.coordinate {
                    Annotation("Tu posición", coordinate: coordinate, anchor: .center) {
                        ZStack {
                            Circle()
                                .fill(accent.opacity(0.22))
                                .frame(width: 44, height: 44)
                            ArrowShape()
                                .fill(Theme.text)
                                .frame(width: 20, height: 30)
                        }
                    }
                    .annotationTitles(.hidden)
                }
            }
            .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
            .environment(\.colorScheme, .dark)
            .opacity(location.hasFix ? 1 : 0.35)
            .accessibilityLabel("Mapa que sigue tu posición, con la ruta recorrida")

            if !location.hasFix {
                Text("Buscando señal GPS…")
                    .font(AppFont.body(16 * u, semibold: true))
                    .foregroundColor(Theme.muted)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            stats
        }
        .onAppear { followCar(animated: false) }
        .onChange(of: location.updateCount) { _, _ in followCar(animated: true) }
        .confirmationDialog("¿Reiniciar el viaje?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reiniciar distancia, máxima y promedio", role: .destructive) { location.resetTrip() }
            Button("Cancelar", role: .cancel) {}
        }
    }

    private func followCar(animated: Bool) {
        guard let coordinate = location.coordinate else { return }
        // Zoom out as speed increases so there is more road ahead.
        let distance = 600 + min(location.speedKmh, 160) * 14
        let newCamera = MapCameraPosition.camera(
            MapCamera(centerCoordinate: coordinate, distance: distance, heading: location.heading ?? 0, pitch: 0)
        )
        if animated {
            withAnimation(.easeInOut(duration: 0.9)) { camera = newCamera }
        } else {
            camera = newCamera
        }
    }

    private var stats: some View {
        Grid(alignment: .leading, horizontalSpacing: 14 * u, verticalSpacing: 12 * u) {
            GridRow {
                stat(Format.decimal(location.distanceMeters / 1000, digits: 1), unit: "km", label: "Distancia")
                stat(location.altitude.map(Format.integer) ?? "—", unit: "m", label: "Altitud")
            }
            GridRow {
                stat(Format.integer(location.maxSpeedKmh), unit: "km/h", label: "Máxima")
                stat(Format.integer(location.averageSpeedKmh), unit: "km/h", label: "Promedio")
            }
        }
        .padding(.horizontal, 18 * u)
        .padding(.top, 40 * u)
        .padding(.bottom, 16 * u)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                stops: [
                    .init(color: Theme.background.opacity(0.97), location: 0),
                    .init(color: Theme.background.opacity(0.9), location: 0.62),
                    .init(color: Theme.background.opacity(0), location: 1),
                ],
                startPoint: .bottom,
                endPoint: .top
            )
        )
        .contentShape(Rectangle())
        .onLongPressGesture { confirmReset = true }
        .accessibilityElement(children: .combine)
        .accessibilityHint("Mantén pulsado para reiniciar el viaje")
        .accessibilityAction(named: "Reiniciar viaje") { confirmReset = true }
    }

    private func stat(_ value: String, unit: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            (Text(value)
                .font(AppFont.body(26 * u, semibold: true))
                + Text(" " + unit)
                .font(AppFont.body(14 * u))
                .foregroundColor(Theme.muted))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(AppFont.body(13 * u))
                .foregroundColor(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
