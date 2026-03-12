//
//  RoomListCell.swift
//  MQTT Dashboard
//

import SwiftUI

/// A cell that displays a grid of room cards
struct RoomListCell: View {
    let title: String
    let icon: String
    let rooms: [RoomConfig]
    let data: [String: Any]?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.02))
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)

            VStack(spacing: 0) {
                // Header
                HStack(spacing: 5) {
                    Image(systemName: icon)
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.4))
                    Text(title)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.45))
                        .tracking(1.5)
                }
                .padding(.top, 8)
                .padding(.bottom, 4)

                // Room cards in a flexible grid
                GeometryReader { geo in
                    let columns = 2
                    let spacing: CGFloat = 5
                    let cardW = (geo.size.width - spacing * CGFloat(columns + 1)) / CGFloat(columns)
                    let rows = (rooms.count + columns - 1) / columns
                    let cardH = (geo.size.height - spacing * CGFloat(rows + 1)) / CGFloat(rows)

                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible(), spacing: spacing), count: columns),
                        spacing: spacing
                    ) {
                        ForEach(rooms) { room in
                            RoomCard(config: room, data: data)
                                .frame(height: cardH)
                        }
                    }
                    .padding(.horizontal, spacing)
                }
            }
        }
    }
}
