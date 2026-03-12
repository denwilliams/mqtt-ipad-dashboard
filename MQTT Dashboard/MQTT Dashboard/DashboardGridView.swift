//
//  DashboardGridView.swift
//  MQTT Dashboard
//

import SwiftUI

struct DashboardGridView: View {
    @ObservedObject var mqttManager: MQTTManager

    // MARK: - Room configs

    private let insideRooms: [RoomConfig] = [
        RoomConfig("br1", name: "Bedroom 1", icon: "bed.double.fill"),
        RoomConfig("br2", name: "Bedroom 2", icon: "bed.double.fill"),
        RoomConfig("bathroom", name: "Bathroom", icon: "shower.fill"),
        RoomConfig("laundry", name: "Laundry", icon: "washer.fill", hasTemp: false),
        RoomConfig("hallway", name: "Hallway", icon: "house.fill"),
    ]

    private let outsideAreas: [RoomConfig] = [
        RoomConfig("porch", name: "Porch", icon: "door.left.hand.open", hasTemp: false),
        RoomConfig("pergola", name: "Pergola", icon: "leaf.fill", hasLights: false),
        RoomConfig("garage", name: "Garage", icon: "car.fill", hasTemp: false),
        RoomConfig("backyard", name: "Backyard", icon: "tree.fill"),
    ]

    var body: some View {
        GeometryReader { geo in
            let spacing: CGFloat = 12
            let centerW = (geo.size.width - spacing * 4) / 2
            let centerH = (geo.size.height - spacing * 4) / 2
            let sideW = (geo.size.width - centerW - spacing * 4) / 2
            let sideH = (geo.size.height - centerH - spacing * 4) / 2

            VStack(spacing: spacing) {
                // Top row
                HStack(spacing: spacing) {
                    WhoIsHomeCell(data: mqttManager.cardData)
                        .frame(width: sideW, height: sideH)
                    HouseStateCell(mqttManager: mqttManager)
                        .frame(width: centerW, height: sideH)
                    EventsCell(data: mqttManager.cardData)
                        .frame(width: sideW, height: sideH)
                }

                // Middle row
                HStack(spacing: spacing) {
                    RoomListCell(
                        title: "INSIDE",
                        icon: "house.fill",
                        rooms: insideRooms,
                        data: mqttManager.cardData
                    )
                    .frame(width: sideW, height: centerH)

                    LivingRoomCell(mqttManager: mqttManager)
                        .frame(width: centerW, height: centerH)

                    RoomListCell(
                        title: "OUTSIDE",
                        icon: "sun.max.fill",
                        rooms: outsideAreas,
                        data: mqttManager.cardData
                    )
                    .frame(width: sideW, height: centerH)
                }

                // Bottom row
                HStack(spacing: spacing) {
                    PlaceholderCell()
                        .frame(width: sideW, height: sideH)
                    AlertsCell(data: mqttManager.cardData)
                        .frame(width: centerW, height: sideH)
                    PlaceholderCell()
                        .frame(width: sideW, height: sideH)
                }
            }
            .padding(spacing)
        }
    }
}

// MARK: - Placeholder for remaining cells

struct PlaceholderCell: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(Color.white.opacity(0.04))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
            )
    }
}
