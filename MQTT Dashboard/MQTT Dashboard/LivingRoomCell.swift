//
//  LivingRoomCell.swift
//  MQTT Dashboard
//

import SwiftUI

// MARK: - Activity Ring

struct ActivityRing: View {
    let progress: Double      // 0.0 – 1.0
    let ringWidth: CGFloat
    let gradient: [Color]
    var trackOpacity: Double = 0.12
    var diameter: CGFloat = 100

    private let startAngle: Double = 135   // 7:30 position
    private let totalArc: Double = 270     // ¾ sweep

    var body: some View {
        let clamped = min(max(progress, 0), 1.0)

        ZStack {
            // Track
            Circle()
                .trim(from: 0, to: totalArc / 360)
                .stroke(Color.white.opacity(trackOpacity), style: StrokeStyle(lineWidth: ringWidth, lineCap: .round))
                .rotationEffect(.degrees(startAngle))

            // Fill
            Circle()
                .trim(from: 0, to: clamped * (totalArc / 360))
                .stroke(
                    AngularGradient(
                        colors: gradient,
                        center: .center,
                        startAngle: .degrees(startAngle),
                        endAngle: .degrees(startAngle + totalArc * clamped)
                    ),
                    style: StrokeStyle(lineWidth: ringWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(startAngle))

            // Glow dot at tip
            if clamped > 0.02 {
                let radius = (diameter - ringWidth) / 2
                Circle()
                    .fill(gradient.last ?? .white)
                    .frame(width: ringWidth, height: ringWidth)
                    .shadow(color: (gradient.last ?? .white).opacity(0.6), radius: ringWidth * 0.5)
                    .offset(y: -radius)
                    .rotationEffect(.degrees(startAngle + totalArc * clamped))
                    .opacity(0.8)
            }
        }
        .frame(width: diameter, height: diameter)
    }
}

// MARK: - Setpoint Tick

struct SetpointTick: View {
    let position: Double
    let diameter: CGFloat
    let ringWidth: CGFloat
    let color: Color

    private let startAngle: Double = 135
    private let totalArc: Double = 270

    var body: some View {
        let radius = (diameter - ringWidth) / 2
        let angle = (startAngle + totalArc * min(max(position, 0), 1)) * .pi / 180

        Circle()
            .fill(color)
            .frame(width: ringWidth + 4, height: ringWidth + 4)
            .shadow(color: color.opacity(0.8), radius: 4)
            .offset(x: radius * cos(angle), y: radius * sin(angle))
    }
}

// MARK: - Living Room Cell

struct LivingRoomCell: View {
    @ObservedObject var mqttManager: MQTTManager
    @State private var dragSetpoint: Int? = nil
    @State private var dragStartY: CGFloat = 0

    // MARK: - Data helpers

    private var tempNumber: Double {
        let s = str("lr_temp", fallback: "22")
        let cleaned = s.replacingOccurrences(of: "°", with: "").replacingOccurrences(of: "C", with: "").trimmingCharacters(in: .whitespaces)
        return Double(cleaned) ?? 22
    }

    private var humidityNumber: Double {
        let s = str("lr_humidity", fallback: "50")
        let cleaned = s.replacingOccurrences(of: "%", with: "").trimmingCharacters(in: .whitespaces)
        return Double(cleaned) ?? 50
    }

    private var hvacMode: String {
        str("lr_hvac_mode", fallback: "off").lowercased()
    }

    private var setpointNumber: Int {
        let s = str("lr_hvac_setpoint", fallback: "22")
        let digits = s.filter { $0.isNumber }
        return Int(digits) ?? 22
    }

    private var displaySetpoint: Int {
        dragSetpoint ?? setpointNumber
    }

    private var presence: String {
        str("lr_presence", fallback: "–")
    }

    private var isOccupied: Bool {
        let p = presence.lowercased()
        return p == "occupied" || p == "home" || p == "detected" || p == "on"
    }

    private var lightsOn: Bool {
        let s = scene.lowercased()
        return s != "off" && s != "–"
    }

    private var scene: String {
        str("lr_scene", fallback: "–")
    }

    private var luxNumber: Double {
        let s = str("lr_lux", fallback: "0")
        let cleaned = s.replacingOccurrences(of: "lux", with: "").trimmingCharacters(in: .whitespaces)
        return Double(cleaned) ?? 0
    }

    private func str(_ key: String, fallback: String) -> String {
        guard let dict = mqttManager.cardData, let val = dict[key] else { return fallback }
        if let s = val as? String { return s }
        if let n = val as? NSNumber { return "\(n)" }
        return "\(val)"
    }

    // MARK: - Computed

    private let tempMin: Double = 16
    private let tempMax: Double = 32

    private var tempProgress: Double {
        (tempNumber - tempMin) / (tempMax - tempMin)
    }

    private var setpointProgress: Double {
        (Double(displaySetpoint) - tempMin) / (tempMax - tempMin)
    }

    private var humidityProgress: Double { humidityNumber / 100.0 }

    private var luxProgress: Double {
        guard luxNumber > 0 else { return 0 }
        return min(log10(luxNumber + 1) / 3.0, 1.0)
    }

    private var climateGradient: [Color] {
        switch hvacMode {
        case "cool": return [.cyan.opacity(0.6), .cyan, .blue]
        case "heat": return [.yellow.opacity(0.6), .orange, .red]
        case "auto": return [.green.opacity(0.6), .green, .mint]
        default:     return [.gray.opacity(0.4), .gray.opacity(0.6), .gray]
        }
    }

    private var lightingGradient: [Color] {
        switch scene.lowercased() {
        case "movie":   return [.indigo.opacity(0.5), .indigo, .purple]
        case "tv":      return [.indigo.opacity(0.5), .blue, .indigo]
        case "off":     return [.gray.opacity(0.3), .gray.opacity(0.5), .gray]
        default:        return [.yellow.opacity(0.5), .yellow, .orange]
        }
    }

    // MARK: - Actions

    private func setHVACMode(_ mode: String) {
        mqttManager.publish(topic: "hvac/lr/mode", message: mode)
    }

    private func setSetpoint(_ value: Int) {
        mqttManager.publish(topic: "hvac/lr/setpoint", message: "\(value)")
    }

    private func setScene(_ sceneName: String) {
        mqttManager.publish(topic: "lighting/lr/scene", message: sceneName)
    }

    // MARK: - Drag gesture

    private var setpointDrag: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                if dragSetpoint == nil {
                    dragSetpoint = setpointNumber
                    dragStartY = value.startLocation.y
                }
                // Every 30pt of vertical drag = 1 degree. Up = hotter.
                let delta = Int((dragStartY - value.location.y) / 30)
                dragSetpoint = min(30, max(16, setpointNumber + delta))
            }
            .onEnded { _ in
                if let final = dragSetpoint {
                    setSetpoint(final)
                }
                dragSetpoint = nil
            }
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            // Card background
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.04))

            // Lights-on center glow
            if lightsOn {
                RadialGradient(
                    colors: [.yellow.opacity(0.08), .yellow.opacity(0.02), .clear],
                    center: .center,
                    startRadius: 0,
                    endRadius: 200
                )
                .clipShape(RoundedRectangle(cornerRadius: 20))
            }

            // Occupied border glow
            if isOccupied {
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.green.opacity(0.2), lineWidth: 25)
                    .blur(radius: 20)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }

            // Border
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(isOccupied ? Color.green.opacity(0.25) : Color.white.opacity(0.1), lineWidth: isOccupied ? 1.5 : 1)

            // Content
            VStack(spacing: 0) {
                header
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                    .padding(.bottom, 6)

                // Main: HVAC left | Rings center | Scenes right
                GeometryReader { geo in
                    let ringArea = min(geo.size.width * 0.5, geo.size.height * 0.85)
                    let sideWidth = (geo.size.width - ringArea) / 2

                    HStack(spacing: 0) {
                        // Left: HVAC modes
                        hvacColumn
                            .frame(width: sideWidth)

                        // Center: Triple rings
                        ringCluster(size: ringArea)
                            .frame(width: ringArea, height: geo.size.height)

                        // Right: Scenes
                        sceneColumn
                            .frame(width: sideWidth)
                    }
                }
            }
        }
        .gesture(setpointDrag)
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "sofa.fill")
                .font(.system(size: 15))
                .foregroundStyle(.white.opacity(0.7))

            Text("Living Room")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white.opacity(0.9))

            Spacer()

            // Setpoint drag hint (only visible while dragging)
            if dragSetpoint != nil {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up.and.down")
                        .font(.system(size: 10))
                    Text("\(displaySetpoint)°")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(climateGradient.last ?? .white)
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: dragSetpoint != nil)
    }

    // MARK: - Ring Cluster

    private func ringCluster(size: CGFloat) -> some View {
        let outerD = size * 0.88
        let middleD = outerD * 0.78
        let innerD = middleD * 0.76
        let outerW: CGFloat = outerD * 0.07
        let middleW: CGFloat = middleD * 0.08
        let innerW: CGFloat = innerD * 0.09

        return ZStack {
            // Outer: Lux / lighting
            ActivityRing(
                progress: luxProgress,
                ringWidth: outerW,
                gradient: lightingGradient,
                diameter: outerD
            )

            // Middle: Temperature
            ActivityRing(
                progress: tempProgress,
                ringWidth: middleW,
                gradient: climateGradient,
                diameter: middleD
            )

            // Setpoint tick on temp ring
            SetpointTick(
                position: setpointProgress,
                diameter: middleD,
                ringWidth: middleW,
                color: .white
            )

            // Inner: Humidity
            ActivityRing(
                progress: humidityProgress,
                ringWidth: innerW,
                gradient: [.cyan.opacity(0.4), .cyan, .blue.opacity(0.8)],
                trackOpacity: 0.08,
                diameter: innerD
            )

            // Center content
            VStack(spacing: 1) {
                Text(String(format: "%.1f°", tempNumber))
                    .font(.system(size: innerD * 0.28, weight: .medium, design: .rounded))
                    .foregroundStyle(.white)

                HStack(spacing: 3) {
                    Image(systemName: "drop.fill")
                        .font(.system(size: innerD * 0.08))
                        .foregroundStyle(.cyan.opacity(0.8))
                    Text(String(format: "%.0f%%", humidityNumber))
                        .font(.system(size: innerD * 0.11, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.6))
                }

                // Setpoint
                Text("SET \(displaySetpoint)°")
                    .font(.system(size: innerD * 0.09, weight: .bold))
                    .foregroundStyle(climateGradient.last ?? .gray)
                    .tracking(0.5)
                    .padding(.top, 2)
            }
        }
    }

    // MARK: - HVAC Column (left)

    private var hvacColumn: some View {
        VStack(spacing: 8) {
            Spacer()

            Text("HVAC")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.white.opacity(0.3))
                .tracking(1.5)

            ForEach(["off", "cool", "heat", "auto"], id: \.self) { mode in
                Button { setHVACMode(mode) } label: {
                    VStack(spacing: 3) {
                        Image(systemName: iconForMode(mode))
                            .font(.system(size: 16))
                        Text(mode.capitalized)
                            .font(.system(size: 9, weight: .medium))
                    }
                    .foregroundStyle(hvacMode == mode ? colorForMode(mode) : .white.opacity(0.25))
                    .frame(width: 52, height: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(hvacMode == mode ? colorForMode(mode).opacity(0.12) : Color.white.opacity(0.03))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(hvacMode == mode ? colorForMode(mode).opacity(0.35) : Color.clear, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }

            Spacer()
        }
    }

    // MARK: - Scene Column (right)

    private var sceneColumn: some View {
        VStack(spacing: 8) {
            Spacer()

            Text("SCENE")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.white.opacity(0.3))
                .tracking(1.5)

            ForEach(sceneList, id: \.name) { s in
                Button { setScene(s.name) } label: {
                    VStack(spacing: 3) {
                        Image(systemName: s.icon)
                            .font(.system(size: 14))
                        Text(s.label)
                            .font(.system(size: 9, weight: .medium))
                    }
                    .foregroundStyle(scene.lowercased() == s.name ? sceneColor(s) : .white.opacity(0.25))
                    .frame(width: 52, height: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(scene.lowercased() == s.name ? sceneColor(s).opacity(0.12) : Color.white.opacity(0.03))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(scene.lowercased() == s.name ? sceneColor(s).opacity(0.35) : Color.clear, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }

            Spacer()
        }
    }

    // MARK: - Scene data

    private struct SceneInfo: Identifiable {
        let name: String
        let label: String
        let icon: String
        let destructive: Bool
        var id: String { name }
    }

    private var sceneList: [SceneInfo] {
        [
            SceneInfo(name: "default", label: "Default", icon: "lightbulb.fill", destructive: false),
            SceneInfo(name: "kitchen", label: "Kitchen", icon: "frying.pan.fill", destructive: false),
            SceneInfo(name: "dining", label: "Dining", icon: "fork.knife", destructive: false),
            SceneInfo(name: "tv", label: "TV", icon: "tv.fill", destructive: false),
            SceneInfo(name: "movie", label: "Movie", icon: "film.fill", destructive: false),
            SceneInfo(name: "off", label: "Off", icon: "power", destructive: true),
        ]
    }

    private func sceneColor(_ s: SceneInfo) -> Color {
        if s.destructive { return .red }
        return lightingGradient.last ?? .yellow
    }

    // MARK: - Helpers

    private func iconForMode(_ mode: String) -> String {
        switch mode {
        case "cool": return "snowflake"
        case "heat": return "flame.fill"
        case "auto": return "arrow.left.arrow.right"
        case "off":  return "power"
        default:     return "questionmark"
        }
    }

    private func colorForMode(_ mode: String) -> Color {
        switch mode {
        case "cool": return .cyan
        case "heat": return .orange
        case "auto": return .green
        case "off":  return .gray
        default:     return .gray
        }
    }
}
