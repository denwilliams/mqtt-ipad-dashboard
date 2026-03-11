//
//  ContentView.swift
//  MQTT Dashboard
//
//  Created by Dennis Williams (Personal) on 5/2/2026.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var settings = MQTTSettings()
    @StateObject private var mqttManager: MQTTManager
    @State private var showingSettings = false

    init() {
        let settings = MQTTSettings()
        let manager = MQTTManager(settings: settings)
        _settings = StateObject(wrappedValue: settings)
        _mqttManager = StateObject(wrappedValue: manager)
    }

    private func handleCardAction(_ data: [String: Any]) {
        // If the action data has a "topic" field, publish the value directly to that topic
        if let topic = data["topic"] as? String {
            let value = data["value"]
            let message: String
            if let stringValue = value as? String {
                message = stringValue
            } else if let jsonData = try? JSONSerialization.data(withJSONObject: value as Any, options: []),
                      let jsonString = String(data: jsonData, encoding: .utf8) {
                message = jsonString
            } else {
                message = "\(value ?? "")"
            }
            mqttManager.publish(topic: topic, message: message)
        }

        // Also publish the full action data to dashboard/action
        if let jsonData = try? JSONSerialization.data(withJSONObject: data, options: []),
           let jsonString = String(data: jsonData, encoding: .utf8) {
            mqttManager.publish(topic: "dashboard/action", message: jsonString)
        }
    }

    var body: some View {
        ZStack {
            // Background
            Color(white: 0.85)
                .ignoresSafeArea()

            // Only show content if brightness > 0
            if mqttManager.currentBrightness > 0 {
                // Connection status dot - top right corner
                VStack {
                    HStack {
                        Spacer()
                        Circle()
                            .fill(mqttManager.isConnected ? Color.green : Color.red)
                            .frame(width: 8, height: 8)
                            .opacity(0.6)
                            .padding(12)
                    }
                    Spacer()
                }

                VStack {
                    // Main content area - columns, cards grid, single card, or text message
                    if !mqttManager.cardColumns.isEmpty {
                        // Render independent columns
                        ScrollView {
                            HStack(alignment: .top, spacing: 16) {
                                ForEach(Array(mqttManager.cardColumns.enumerated()), id: \.offset) { colIndex, column in
                                    VStack(spacing: 12) {
                                        ForEach(Array(column.enumerated()), id: \.offset) { cardIndex, cardPayload in
                                            AdaptiveCardView(cardPayload: cardPayload, data: mqttManager.cardData, onAction: handleCardAction)
                                                .frame(maxWidth: .infinity)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .top)
                                }
                            }
                            .padding()
                        }
                    } else if !mqttManager.adaptiveCards.isEmpty {
                        // Render multiple cards in 3-column grid
                        ScrollView {
                            LazyVGrid(columns: [
                                GridItem(.flexible(), spacing: 16),
                                GridItem(.flexible(), spacing: 16),
                                GridItem(.flexible(), spacing: 16)
                            ], spacing: 16) {
                                ForEach(Array(mqttManager.adaptiveCards.enumerated()), id: \.offset) { index, cardPayload in
                                    AdaptiveCardView(cardPayload: cardPayload, data: mqttManager.cardData, onAction: handleCardAction)
                                        .frame(maxWidth: .infinity)
                                }
                            }
                            .padding()
                        }
                    } else if let cardPayload = mqttManager.adaptiveCardPayload {
                        // Render single Adaptive Card with optional data binding
                        ScrollView {
                            AdaptiveCardView(cardPayload: cardPayload, data: mqttManager.cardData, onAction: handleCardAction)
                                .frame(maxWidth: .infinity)
                                .padding()
                        }
                    } else {
                        // Show text message
                        Text(mqttManager.currentMessage)
                            .font(.system(size: 48, weight: .medium))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .padding()
                    }

                }
            }
        }
        .onAppear {
            // Disable idle timer for always-on display
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            // Re-enable idle timer when view disappears
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .gesture(
            // Triple-tap gesture to open settings
            TapGesture(count: 3)
                .onEnded { _ in
                    showingSettings = true
                }
        )
        .sheet(isPresented: $showingSettings) {
            SettingsView(settings: settings, mqttManager: mqttManager)
        }
    }
}

#Preview {
    ContentView()
}
