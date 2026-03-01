# CLAUDE.md

## Project

iOS/iPadOS kiosk dashboard for home automation. Displays content controlled via MQTT. Always-on, Guided Access deployment on iPads.

## Build

Xcode project at `MQTT Dashboard/MQTT Dashboard.xcodeproj`. Targets iOS/iPadOS 17.7+. Swift 5.7+, SwiftUI, Combine.

## Dependencies

- **CocoaMQTT** (2.1.8) + **Starscream** (4.0.4) - MQTT client
- **AdaptiveCards** - Card rendering

## Key Files

- `ContentView.swift` - Main dashboard view, 3-column card grid, brightness-based content hiding
- `MQTTManager.swift` - MQTT connection, message handling, auto-reconnect
- `MQTTSettings.swift` - Persisted settings via UserDefaults (host, port, credentials)
- `SettingsView.swift` - Config UI (triple-tap to open)
- `AdaptiveCardView.swift` - UIViewRepresentable wrapper for Adaptive Cards

## MQTT Topics

Subscribes to `dashboard/#`:
- `dashboard/content` - `{"message":"..."}`, `{"card":{...}}`, or `{"cards":[...]}`
- `dashboard/data` - JSON key-value pairs for card template `${var}` binding
- `dashboard/brightness` - Integer 0-100 (0 = blank screen for burn-in protection)

## Architecture Notes

- Brightness 0 hides all content (black screen)
- Cards display in 3-column LazyVGrid (L-R fill order)
- Settings persisted in UserDefaults, loaded on launch
- Idle timer disabled for always-on operation
