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

    var body: some View {
        ZStack {
            // Background
            Color.black
                .ignoresSafeArea()

            // Only show content if brightness > 0
            if mqttManager.currentBrightness > 0 {
                VStack {
                    // Main content area - cards grid, single card, or text message
                    if !mqttManager.adaptiveCards.isEmpty {
                        // Render multiple cards in 3-column grid
                        ScrollView {
                            LazyVGrid(columns: [
                                GridItem(.flexible(), spacing: 16),
                                GridItem(.flexible(), spacing: 16),
                                GridItem(.flexible(), spacing: 16)
                            ], spacing: 16) {
                                ForEach(Array(mqttManager.adaptiveCards.enumerated()), id: \.offset) { index, cardPayload in
                                    AdaptiveCardView(cardPayload: cardPayload, data: mqttManager.cardData)
                                        .frame(maxWidth: .infinity)
                                }
                            }
                            .padding()
                        }
                    } else if let cardPayload = mqttManager.adaptiveCardPayload {
                        // Render single Adaptive Card with optional data binding
                        ScrollView {
                            AdaptiveCardView(cardPayload: cardPayload, data: mqttManager.cardData)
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

                    Spacer()
                        .frame(height: 40)

                    // Connection status indicator (subtle)
                    HStack {
                        Circle()
                            .fill(mqttManager.isConnected ? Color.green : Color.red)
                            .frame(width: 12, height: 12)

                        Text(mqttManager.connectionStatus)
                            .font(.system(size: 14))
                            .foregroundColor(.gray)
                    }
                    .padding()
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
