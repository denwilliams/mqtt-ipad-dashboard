//
//  HouseStateCell.swift
//  MQTT Dashboard
//

import SwiftUI

struct HouseStateCell: View {
    @ObservedObject var mqttManager: MQTTManager

    private let states = ["Sleep", "Home", "Away", "Holiday"]

    private var currentState: String {
        guard let dict = mqttManager.cardData, let val = dict["house_state"] else { return "Home" }
        if let s = val as? String { return s }
        return "\(val)"
    }

    private var currentIndex: Int {
        states.firstIndex(where: { $0.lowercased() == currentState.lowercased() }) ?? 1
    }

    private func setState(_ state: String) {
        mqttManager.publish(topic: "house/state", message: state.lowercased())
    }

    private func iconFor(_ state: String) -> String {
        switch state.lowercased() {
        case "sleep":   return "moon.fill"
        case "home":    return "house.fill"
        case "away":    return "figure.walk"
        case "holiday": return "airplane"
        default:        return "house.fill"
        }
    }

    private func colorFor(_ state: String) -> Color {
        switch state.lowercased() {
        case "sleep":   return .indigo
        case "home":    return .green
        case "away":    return .orange
        case "holiday": return .cyan
        default:        return .white
        }
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.04))
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)

            VStack(spacing: 6) {
                // Header
                HStack(spacing: 5) {
                    Image(systemName: "house.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.4))
                    Text("STATE")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.45))
                        .tracking(1.5)
                }

                Spacer()

                // Current state — big icon + label
                let color = colorFor(currentState)

                Image(systemName: iconFor(currentState))
                    .font(.system(size: 32))
                    .foregroundStyle(color)
                    .shadow(color: color.opacity(0.4), radius: 8)

                Text(currentState.capitalized)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))

                // Dots indicator
                HStack(spacing: 6) {
                    ForEach(states, id: \.self) { state in
                        Circle()
                            .fill(state.lowercased() == currentState.lowercased()
                                  ? colorFor(state) : .white.opacity(0.15))
                            .frame(width: 6, height: 6)
                    }
                }
                .padding(.top, 2)

                Spacer()

                // Hint
                HStack(spacing: 3) {
                    Image(systemName: "hand.draw.fill")
                        .font(.system(size: 8))
                    Text("Swipe to change")
                        .font(.system(size: 8))
                }
                .foregroundStyle(.white.opacity(0.2))
                .padding(.bottom, 4)
            }
            .padding(.top, 8)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 20)
                .onEnded { value in
                    let horizontal = value.translation.width
                    if abs(horizontal) > abs(value.translation.height) {
                        if horizontal < 0 {
                            // Swipe left — next state
                            let next = min(currentIndex + 1, states.count - 1)
                            setState(states[next])
                        } else {
                            // Swipe right — previous state
                            let prev = max(currentIndex - 1, 0)
                            setState(states[prev])
                        }
                    }
                }
        )
    }
}
