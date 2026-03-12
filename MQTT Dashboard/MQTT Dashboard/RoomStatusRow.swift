//
//  RoomStatusRow.swift
//  MQTT Dashboard
//

import SwiftUI

/// Describes which sensors a room has
struct RoomConfig: Identifiable {
    let id: String        // data key prefix, e.g. "br1"
    let name: String      // display name
    let icon: String      // SF Symbol
    let hasTemp: Bool
    let hasLights: Bool

    init(_ id: String, name: String, icon: String,
         hasTemp: Bool = true, hasLights: Bool = true) {
        self.id = id
        self.name = name
        self.icon = icon
        self.hasTemp = hasTemp
        self.hasLights = hasLights
    }
}

/// Visual room card — mini temp ring, green presence glow, light indicator
struct RoomCard: View {
    let config: RoomConfig
    let data: [String: Any]?

    private func str(_ suffix: String) -> String? {
        guard let dict = data, let val = dict["\(config.id)_\(suffix)"] else { return nil }
        if let s = val as? String { return s }
        if let n = val as? NSNumber { return "\(n)" }
        return "\(val)"
    }

    private var isOccupied: Bool {
        guard let p = str("presence")?.lowercased() else { return false }
        return p == "occupied" || p == "home" || p == "detected" || p == "on"
    }

    private var lightsOn: Bool {
        guard let l = str("lights")?.lowercased() else { return false }
        return l.contains("on") || l.contains("100") || (Double(l) ?? 0) > 0
    }

    private var tempNumber: Double? {
        guard config.hasTemp, let s = str("temp") else { return nil }
        let cleaned = s.replacingOccurrences(of: "°", with: "")
            .replacingOccurrences(of: "C", with: "")
            .trimmingCharacters(in: .whitespaces)
        return Double(cleaned)
    }

    /// Map temp to 0–1 over 16–32 range
    private var tempProgress: Double {
        guard let t = tempNumber else { return 0 }
        return min(max((t - 16) / 16, 0), 1)
    }

    /// Color-code by temperature: blue→green→orange→red
    private var tempColor: Color {
        guard let t = tempNumber else { return .gray }
        if t < 19 { return .cyan }
        if t < 22 { return .green }
        if t < 25 { return .orange }
        return .red
    }

    private var tempGradient: [Color] {
        guard let t = tempNumber else { return [.gray.opacity(0.4), .gray] }
        if t < 19 { return [.cyan.opacity(0.5), .cyan] }
        if t < 22 { return [.green.opacity(0.5), .green] }
        if t < 25 { return [.orange.opacity(0.5), .orange] }
        return [.orange.opacity(0.5), .red]
    }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let ringSize = size * 0.58
            let ringWidth = ringSize * 0.1

            ZStack {
                // Card background
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white.opacity(0.03))

                // Lights-on center glow
                if lightsOn {
                    RadialGradient(
                        colors: [.yellow.opacity(0.1), .yellow.opacity(0.03), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: size * 0.5
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                // Presence border glow
                if isOccupied {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.green.opacity(0.2), lineWidth: 15)
                        .blur(radius: 12)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                // Border
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        isOccupied ? Color.green.opacity(0.25) : Color.white.opacity(0.08),
                        lineWidth: isOccupied ? 1.2 : 0.5
                    )

                VStack(spacing: 2) {
                    // Room name + light dot
                    HStack(spacing: 4) {
                        Image(systemName: config.icon)
                            .font(.system(size: 9))
                            .foregroundStyle(.white.opacity(0.4))
                        Text(config.name)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.white.opacity(0.6))
                            .lineLimit(1)
                        Spacer()
                        if config.hasLights {
                            Circle()
                                .fill(lightsOn ? .yellow : .white.opacity(0.1))
                                .frame(width: 5, height: 5)
                                .shadow(color: lightsOn ? .yellow.opacity(0.5) : .clear, radius: 3)
                        }
                    }
                    .padding(.horizontal, 8)

                    if config.hasTemp {
                        // Temp ring
                        ZStack {
                            ActivityRing(
                                progress: tempProgress,
                                ringWidth: ringWidth,
                                gradient: tempGradient,
                                trackOpacity: 0.08,
                                diameter: ringSize
                            )

                            // Temp number
                            if let t = tempNumber {
                                Text(String(format: "%.0f°", t))
                                    .font(.system(size: ringSize * 0.32, weight: .medium, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.9))
                            }
                        }
                        .frame(height: ringSize)
                    } else {
                        // No temp — just show icon larger
                        Spacer()
                        Image(systemName: config.icon)
                            .font(.system(size: size * 0.22))
                            .foregroundStyle(.white.opacity(0.2))
                        Spacer()
                    }
                }
                .padding(.vertical, 6)
            }
        }
    }
}
