//
//  SettingsView.swift
//  MQTT Dashboard
//
//  Created by Dennis Williams (Personal) on 5/2/2026.
//

import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: MQTTSettings
    @ObservedObject var mqttManager: MQTTManager
    @Environment(\.dismiss) var dismiss

    @State private var showingSaveConfirmation = false

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("MQTT Broker")) {
                    TextField("Host", text: $settings.host)
                        .textContentType(.URL)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)

                    HStack {
                        Text("Port")
                        Spacer()
                        TextField("Port", value: $settings.port, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                    }
                }

                Section(header: Text("Authentication")) {
                    TextField("Username", text: $settings.username)
                        .textContentType(.username)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)

                    SecureField("Password", text: $settings.password)
                        .textContentType(.password)
                }

                Section(header: Text("Client Configuration")) {
                    TextField("Client ID", text: $settings.clientID)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)

                    Button("Generate New Client ID") {
                        settings.clientID = "ipad-dashboard-\(UUID().uuidString)"
                    }
                }

                Section(header: Text("Connection")) {
                    HStack {
                        Text("Status")
                        Spacer()
                        Circle()
                            .fill(mqttManager.isConnected ? Color.green : Color.red)
                            .frame(width: 12, height: 12)
                        Text(mqttManager.isConnected ? "Connected" : "Disconnected")
                            .foregroundColor(.gray)
                    }

                    Button("Reconnect with New Settings") {
                        mqttManager.reconnect()
                        showingSaveConfirmation = true

                        // Dismiss after a delay
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            dismiss()
                        }
                    }
                    .disabled(settings.host.isEmpty)
                }
            }
            .navigationTitle("MQTT Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .alert("Reconnecting", isPresented: $showingSaveConfirmation) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Applying new settings and reconnecting to MQTT broker...")
            }
        }
    }
}
