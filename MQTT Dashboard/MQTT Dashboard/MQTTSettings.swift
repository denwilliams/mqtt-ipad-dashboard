//
//  MQTTSettings.swift
//  MQTT Dashboard
//
//  Created by Dennis Williams (Personal) on 5/2/2026.
//

import Foundation
import Combine

class MQTTSettings: ObservableObject {
    @Published var host: String
    @Published var port: Int
    @Published var username: String
    @Published var password: String
    @Published var clientID: String

    private var cancellables = Set<AnyCancellable>()

    init() {
        // Load from UserDefaults or use defaults
        self.host = UserDefaults.standard.string(forKey: "mqtt_host") ?? "localhost"
        self.port = UserDefaults.standard.integer(forKey: "mqtt_port") != 0
            ? UserDefaults.standard.integer(forKey: "mqtt_port")
            : 1883
        self.username = UserDefaults.standard.string(forKey: "mqtt_username") ?? ""
        self.password = UserDefaults.standard.string(forKey: "mqtt_password") ?? ""
        self.clientID = UserDefaults.standard.string(forKey: "mqtt_client_id") ?? "ipad-dashboard-\(UUID().uuidString)"

        // If client ID was auto-generated, save it
        if UserDefaults.standard.string(forKey: "mqtt_client_id") == nil {
            UserDefaults.standard.set(clientID, forKey: "mqtt_client_id")
        }

        // Persist changes to UserDefaults
        $host.sink { UserDefaults.standard.set($0, forKey: "mqtt_host") }.store(in: &cancellables)
        $port.sink { UserDefaults.standard.set($0, forKey: "mqtt_port") }.store(in: &cancellables)
        $username.sink { UserDefaults.standard.set($0, forKey: "mqtt_username") }.store(in: &cancellables)
        $password.sink { UserDefaults.standard.set($0, forKey: "mqtt_password") }.store(in: &cancellables)
        $clientID.sink { UserDefaults.standard.set($0, forKey: "mqtt_client_id") }.store(in: &cancellables)
    }
}
