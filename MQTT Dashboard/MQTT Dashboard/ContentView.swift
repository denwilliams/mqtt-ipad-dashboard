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
            Color(white: 0.08)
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

                // Native dashboard grid
                DashboardGridView(mqttManager: mqttManager)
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
