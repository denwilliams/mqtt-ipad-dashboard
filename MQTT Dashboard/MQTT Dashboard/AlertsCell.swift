//
//  AlertsCell.swift
//  MQTT Dashboard
//

import SwiftUI

struct AlertsCell: View {
    let data: [String: Any]?

    private func str(_ key: String) -> String? {
        guard let dict = data, let val = dict[key] else { return nil }
        if let s = val as? String, !s.isEmpty { return s }
        let str = "\(val)"
        return str.isEmpty ? nil : str
    }

    private func alertColor(_ index: Int) -> Color {
        guard let c = str("alert_\(index)_color")?.lowercased() else { return .orange }
        switch c {
        case "attention", "red":    return .red
        case "warning", "orange":   return .orange
        case "good", "green":       return .green
        case "accent", "blue":      return .blue
        default:                    return .orange
        }
    }

    private func hasAlert(_ index: Int) -> Bool {
        str("alert_\(index)_title") != nil
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.04))
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 5) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.orange.opacity(0.5))
                    Text("ALERTS")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.45))
                        .tracking(1.5)
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .padding(.bottom, 6)

                GeometryReader { geo in
                    HStack(spacing: 8) {
                        ForEach(1...3, id: \.self) { i in
                            if hasAlert(i) {
                                alertCard(index: i)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                    }
                    .padding(.horizontal, 8)
                }
            }
        }
    }

    private func alertCard(index: Int) -> some View {
        let color = alertColor(index)
        let title = str("alert_\(index)_title") ?? ""
        let message = str("alert_\(index)_message") ?? ""
        let time = str("alert_\(index)_time") ?? ""

        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(color)
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(color)
                    .lineLimit(1)
            }

            Text(message)
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.6))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            HStack(spacing: 3) {
                Image(systemName: "clock")
                    .font(.system(size: 8))
                Text(time)
                    .font(.system(size: 9))
            }
            .foregroundStyle(.white.opacity(0.3))
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(color.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(color.opacity(0.15), lineWidth: 0.5)
        )
    }
}
