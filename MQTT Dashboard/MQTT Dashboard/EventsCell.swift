//
//  EventsCell.swift
//  MQTT Dashboard
//

import SwiftUI

struct EventsCell: View {
    let data: [String: Any]?

    private func str(_ key: String) -> String? {
        guard let dict = data, let val = dict[key] else { return nil }
        if let s = val as? String, !s.isEmpty { return s }
        let str = "\(val)"
        return str.isEmpty ? nil : str
    }

    /// Reads event_1_title … event_N_title from data, or falls back to placeholders
    private var events: [(title: String, time: String, color: Color)] {
        var result: [(String, String, Color)] = []
        for i in 1...5 {
            if let title = str("event_\(i)_title") {
                let time = str("event_\(i)_time") ?? ""
                let color = eventColor(str("event_\(i)_color"))
                result.append((title, time, color))
            }
        }
        if result.isEmpty {
            // Placeholders
            result = [
                ("No upcoming events", "", .white),
            ]
        }
        return result
    }

    private func eventColor(_ c: String?) -> Color {
        switch c?.lowercased() {
        case "red", "attention":  return .red
        case "orange", "warning": return .orange
        case "green", "good":     return .green
        case "blue", "accent":    return .blue
        case "purple":            return .purple
        default:                  return .white
        }
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.04))
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 5) {
                    Image(systemName: "calendar")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.4))
                    Text("UPCOMING")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.45))
                        .tracking(1.5)
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .padding(.bottom, 6)

                VStack(spacing: 3) {
                    ForEach(Array(events.enumerated()), id: \.offset) { _, event in
                        eventRow(title: event.title, time: event.time, color: event.color)
                    }
                }
                .padding(.horizontal, 8)

                Spacer(minLength: 0)
            }
        }
    }

    private func eventRow(title: String, time: String, color: Color) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 1.5)
                .fill(color.opacity(0.6))
                .frame(width: 3, height: 20)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(1)
                if !time.isEmpty {
                    Text(time)
                        .font(.system(size: 9))
                        .foregroundStyle(.white.opacity(0.35))
                }
            }

            Spacer()
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white.opacity(0.02))
        )
    }
}
