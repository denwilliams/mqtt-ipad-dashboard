//
//  MQTTManager.swift
//  MQTT Dashboard
//
//  Created by Dennis Williams (Personal) on 5/2/2026.
//

import Foundation
import UIKit
import CocoaMQTT
import Combine

class MQTTManager: ObservableObject {
    @Published var isConnected = false
    @Published var currentMessage = "Connecting to MQTT..."
    @Published var connectionStatus = "Initializing..."
    @Published var adaptiveCardPayload: String?
    @Published var adaptiveCards: [String] = [] // Array of card payloads for grid display
    @Published var cardColumns: [[String]] = [] // Independent columns of cards
    @Published var cardData: [String: Any]?
    @Published var currentBrightness: Int = 100 // Track current brightness (0-100)

    private var mqttClient: CocoaMQTT5?
    private let settings: MQTTSettings

    init(settings: MQTTSettings) {
        self.settings = settings
        setupMQTT()
    }

    private func setupMQTT() {
        let mqtt = CocoaMQTT5(clientID: settings.clientID, host: settings.host, port: UInt16(settings.port))
        mqtt.username = settings.username
        mqtt.password = settings.password
        mqtt.keepAlive = 60
        mqtt.delegate = self
        mqtt.autoReconnect = true
        mqtt.autoReconnectTimeInterval = 1

        self.mqttClient = mqtt
        connect()
    }

    func reconnect() {
        // Disconnect existing client
        mqttClient?.disconnect()
        mqttClient = nil

        // Setup new connection with updated settings
        setupMQTT()
    }

    func connect() {
        connectionStatus = "Connecting to \(settings.host):\(settings.port)..."
        _ = mqttClient?.connect()
    }

    func disconnect() {
        mqttClient?.disconnect()
    }

    func publish(topic: String, message: String) {
        let mqttMessage = CocoaMQTT5Message(topic: topic, string: message)
        mqttClient?.publish(mqttMessage, properties: MqttPublishProperties())
        print("📤 Published to \(topic): \(message)")
    }
}

// MARK: - CocoaMQTT5Delegate
extension MQTTManager: CocoaMQTT5Delegate {
    func mqtt5(_ mqtt5: CocoaMQTT5, didConnectAck ack: CocoaMQTTCONNACKReasonCode, connAckData: MqttDecodeConnAck?) {
        if ack == .success {
            DispatchQueue.main.async {
                self.isConnected = true
                self.connectionStatus = "Connected"
                self.currentMessage = "Waiting for messages..."
            }

            // Subscribe to each topic individually (not dashboard/# which would echo
            // back our own dashboard/action publishes). retainHandling must be
            // .sendOnSubscribe — CocoaMQTT5 defaults to .none which skips retained messages.
            for topic in ["dashboard/content", "dashboard/data", "dashboard/brightness"] {
                let sub = MqttSubscription(topic: topic, qos: .qos1)
                sub.retainHandling = .sendOnSubscribe
                mqtt5.subscribe([sub])
            }
        } else {
            DispatchQueue.main.async {
                self.connectionStatus = "Connection rejected: \(ack)"
            }
        }
    }

    func mqtt5(_ mqtt5: CocoaMQTT5, didPublishMessage message: CocoaMQTT5Message, id: UInt16) {
        // Not used for receiving messages
    }

    func mqtt5(_ mqtt5: CocoaMQTT5, didPublishAck id: UInt16, pubAckData: MqttDecodePubAck?) {
        // Not used in Phase 1
    }

    func mqtt5(_ mqtt5: CocoaMQTT5, didPublishRec id: UInt16, pubRecData: MqttDecodePubRec?) {
        // Not used in Phase 1
    }

    func mqtt5(_ mqtt5: CocoaMQTT5, didReceiveMessage message: CocoaMQTT5Message, id: UInt16, publishData: MqttDecodePublish?) {
        guard let payload = message.string else { return }

        print("📩 Received on \(message.topic): \(payload)")

        switch message.topic {
        case "dashboard/content":
            handleContentMessage(payload)
        case "dashboard/data":
            handleDataMessage(payload)
        case "dashboard/brightness":
            handleBrightnessMessage(payload)
        default:
            print("⚠️ Unknown topic: \(message.topic)")
        }
    }

    func mqtt5(_ mqtt5: CocoaMQTT5, didSubscribeTopics success: NSDictionary, failed: [String], subAckData: MqttDecodeSubAck?) {
        print("✅ Subscribed to topics: \(success)")
        if !failed.isEmpty {
            print("❌ Failed to subscribe: \(failed)")
        }
    }

    func mqtt5(_ mqtt5: CocoaMQTT5, didUnsubscribeTopics topics: [String], unsubAckData: MqttDecodeUnsubAck?) {
        print("Unsubscribed from: \(topics)")
    }

    func mqtt5DidPing(_ mqtt5: CocoaMQTT5) {
        // Keepalive ping
    }

    func mqtt5DidReceivePong(_ mqtt5: CocoaMQTT5) {
        // Keepalive pong
    }

    func mqtt5DidDisconnect(_ mqtt5: CocoaMQTT5, withError err: Error?) {
        DispatchQueue.main.async {
            self.isConnected = false
            if let error = err {
                self.connectionStatus = "Disconnected: \(error.localizedDescription)"
            } else {
                self.connectionStatus = "Disconnected"
            }
        }
    }

    func mqtt5(_ mqtt5: CocoaMQTT5, didReceiveDisconnectReasonCode reasonCode: CocoaMQTTDISCONNECTReasonCode) {
        print("Disconnect reason: \(reasonCode)")
    }

    func mqtt5(_ mqtt5: CocoaMQTT5, didReceiveAuthReasonCode reasonCode: CocoaMQTTAUTHReasonCode) {
        print("Auth reason: \(reasonCode)")
    }

    // MARK: - Message Handlers

    private func handleContentMessage(_ payload: String) {
        guard let data = payload.data(using: .utf8) else {
            print("⚠️ Failed to convert payload to data")
            return
        }

        // Try to parse as JSON
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            print("⚠️ Failed to parse dashboard/content JSON: \(payload)")
            return
        }

        // Check for "columns" field first (independent columns of cards)
        if let columnsArray = json["columns"] as? [[[String: Any]]] {
            let columns = columnsArray.map { column in
                column.compactMap { card -> String? in
                    guard let cardData = try? JSONSerialization.data(withJSONObject: card, options: []),
                          let cardString = String(data: cardData, encoding: .utf8) else {
                        return nil
                    }
                    return cardString
                }
            }

            DispatchQueue.main.async {
                self.cardColumns = columns
                self.adaptiveCards = []
                self.adaptiveCardPayload = nil
                self.currentMessage = ""
            }
            return
        }

        // Check for "cards" field (array of Adaptive Cards for grid)
        if let cardsArray = json["cards"] as? [[String: Any]] {
            let cardStrings = cardsArray.compactMap { card -> String? in
                guard let cardData = try? JSONSerialization.data(withJSONObject: card, options: []),
                      let cardString = String(data: cardData, encoding: .utf8) else {
                    return nil
                }
                return cardString
            }

            DispatchQueue.main.async {
                self.adaptiveCards = cardStrings
                self.cardColumns = []
                self.adaptiveCardPayload = nil
                self.currentMessage = ""
            }
            return
        }

        // Check for "card" field (single Adaptive Card)
        if let card = json["card"] {
            if let cardData = try? JSONSerialization.data(withJSONObject: card, options: []),
               let cardString = String(data: cardData, encoding: .utf8) {
                DispatchQueue.main.async {
                    self.adaptiveCardPayload = cardString
                    self.adaptiveCards = []
                    self.cardColumns = []
                    self.currentMessage = ""
                }
                return
            }
        }

        // Fall back to "message" field
        if let message = json["message"] as? String {
            DispatchQueue.main.async {
                self.currentMessage = message
                self.adaptiveCardPayload = nil
                self.adaptiveCards = []
                self.cardColumns = []
                self.cardData = nil
            }
        } else {
            print("⚠️ No 'columns', 'cards', 'card', or 'message' field found in payload")
        }
    }

    private func handleDataMessage(_ payload: String) {
        guard let data = payload.data(using: .utf8) else {
            print("⚠️ Failed to convert payload to data")
            return
        }

        // Parse as JSON object
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            print("⚠️ Failed to parse dashboard/data JSON: \(payload)")
            return
        }

        DispatchQueue.main.async {
            self.cardData = json
            print("✅ Updated card data with \(json.keys.count) keys")
        }
    }

    private func handleBrightnessMessage(_ payload: String) {
        var brightnessValue: Int?

        // Try to parse as plain integer
        if let value = Int(payload) {
            brightnessValue = value
        }
        // Try to parse as JSON with "value" field
        else if let data = payload.data(using: .utf8),
                let json = try? JSONDecoder().decode([String: Int].self, from: data),
                let value = json["value"] {
            brightnessValue = value
        }

        if let brightness = brightnessValue {
            let clampedBrightness = max(0, min(100, brightness))
            let screenBrightness = CGFloat(clampedBrightness) / 100.0

            DispatchQueue.main.async {
                self.currentBrightness = clampedBrightness

                // Get screen through window scene (iOS 13+)
                if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                   let screen = windowScene.windows.first?.screen {
                    screen.brightness = screenBrightness
                    print("🔆 Brightness set to \(clampedBrightness)%")
                }
            }
        } else {
            print("⚠️ Failed to parse dashboard/brightness: \(payload)")
        }
    }
}
