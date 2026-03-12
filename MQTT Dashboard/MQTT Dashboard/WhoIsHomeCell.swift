//
//  WhoIsHomeCell.swift
//  MQTT Dashboard
//

import SwiftUI

struct WhoIsHomeCell: View {
    let data: [String: Any]?

    private struct Person {
        let name: String
        let colorKey: String
        let statusKey: String
    }

    private let people: [Person] = [
        Person(name: "Den", colorKey: "home_den_color", statusKey: "home_den_status"),
        Person(name: "Kylie", colorKey: "home_kylie_color", statusKey: "home_kylie_status"),
        Person(name: "Guest", colorKey: "home_guest_color", statusKey: "home_guest_status"),
    ]

    private func str(_ key: String) -> String {
        guard let dict = data, let val = dict[key] else { return "–" }
        if let s = val as? String { return s }
        return "\(val)"
    }

    private func isHome(_ person: Person) -> Bool {
        let color = str(person.colorKey).lowercased()
        let status = str(person.statusKey).lowercased()
        return color == "good" || color == "green" || status.contains("home")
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
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.4))
                    Text("WHO'S HOME")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.45))
                        .tracking(1.5)
                }
                .padding(.top, 2)

                // People
                ForEach(people, id: \.name) { person in
                    personRow(person)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.top, 8)
        }
    }

    private func personRow(_ person: Person) -> some View {
        let home = isHome(person)
        let status = str(person.statusKey)

        return HStack(spacing: 8) {
            // Avatar circle with presence glow
            ZStack {
                Circle()
                    .fill(home ? Color.green.opacity(0.15) : Color.white.opacity(0.05))
                    .frame(width: 32, height: 32)
                if home {
                    Circle()
                        .stroke(Color.green.opacity(0.3), lineWidth: 2)
                        .frame(width: 32, height: 32)
                        .shadow(color: .green.opacity(0.4), radius: 4)
                }
                Image(systemName: "person.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(home ? .green : .white.opacity(0.25))
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(person.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(home ? .white.opacity(0.9) : .white.opacity(0.4))
                Text(status)
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.35))
                    .lineLimit(1)
            }

            Spacer()
        }
    }
}
