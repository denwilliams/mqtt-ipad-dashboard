# Product Specification: iPad Home Automation Kiosk Dashboard

## Product Overview

A native iOS/iPadOS application that serves as a always-on, remotely-controllable kiosk display for home automation. The app maintains persistent MQTT connectivity to receive real-time content updates and brightness control commands.

## Core Requirements

### 1. Kiosk Functionality
- **Always-On Display**: Disable iOS idle timer to prevent screen sleep
- **Single-Purpose Mode**: Designed for Guided Access deployment
- **Persistent Running**: Continue MQTT connection in foreground indefinitely

### 2. MQTT Integration

**Connection Settings:**
- Broker URL (host:port)
- Client ID (default: auto-generated UUID)
- Username/Password (optional)
- TLS/SSL support
- Last Will and Testament (LWT) configuration

**Topic Subscription:**
- Subscribe to `dashboard/#` wildcard pattern
- Support for QoS 0, 1, and 2
- Retained message handling

### 3. Supported MQTT Topics

#### `dashboard/content`
**Payload Format:** JSON
```json
{
  "message": "string"
}
```

**Behavior:**
- Display message text centered on screen
- Replace previous content immediately
- Handle malformed JSON gracefully (log error, retain previous content)

#### `dashboard/brightness`
**Payload Format:** Integer (0-100)
```json
50
```
or
```json
{
  "value": 50
}
```

**Behavior:**
- 0 = minimum brightness (not completely off, iOS limitation ~0.01)
- 100 = maximum brightness (1.0)
- Linear interpolation between values
- Smooth transition animation (0.5s default)
- Clamp out-of-range values
- Apply to `UIScreen.main.brightness`

## User Interface

### Display States

**1. Connected State**
- Show current `dashboard/content` message
- Subtle connection indicator (small icon/dot in corner)
- Configurable background color
- Configurable text color and font size

**2. Disconnected State**
- Display "Disconnected from MQTT" message
- Show last known content (dimmed/watermarked)
- Auto-reconnect attempt indicator
- Show reconnection countdown/status

**3. Configuration Mode**
- Settings screen accessible via gesture (e.g., 3-finger swipe or triple-tap)
- MQTT broker configuration form
- Connection test button
- Exit to kiosk mode button

### Accessibility
- Support Dynamic Type for message display
- VoiceOver support for configuration screens
- High contrast mode support

## Suggested Enhancements

### A. Additional MQTT Topics

**`dashboard/config`** - Runtime configuration
```json
{
  "backgroundColor": "#000000",
  "textColor": "#FFFFFF",
  "fontSize": 48,
  "textAlign": "center"
}
```

**`dashboard/screen/state`** - Explicit screen state control
```json
{
  "state": "on|off|dim",
  "brightness": 50  // optional override
}
```

**`dashboard/heartbeat/request`** - Request device to publish status
```json
{
  "requestId": "abc123"
}
```

**`dashboard/health`** - Device publishes status (publish topic)
```json
{
  "status": "online",
  "brightness": 50,
  "lastContentUpdate": "2024-02-04T10:30:00Z",
  "uptime": 86400,
  "batteryLevel": 85,
  "isCharging": true
}
```

### B. Interaction Features

**Tap-to-Wake:**
- Tap anywhere to temporarily boost brightness to 100% for 30 seconds
- Useful for checking time or interacting when in dark/dim mode
- Configurable timeout via MQTT

**Gesture-Protected Settings:**
- Require specific gesture (e.g., 4-finger swipe down) to access settings
- Prevents accidental configuration changes in kiosk mode

### C. Reliability Features

**Auto-Reconnect:**
- Exponential backoff (1s, 2s, 4s, 8s, max 60s)
- Visual feedback during reconnection attempts
- Configurable max retry attempts

**Offline Queue:**
- Queue health/heartbeat messages when offline
- Publish on reconnection (optional, configurable)

**Connection Watchdog:**
- Ping/keepalive every 30s
- Detect stale connections
- Force reconnect if no messages received in X minutes

### D. Content Type Extensions (Future)

**`dashboard/content` extended schema:**
```json
{
  "type": "message|image|html|multi",
  "message": "string",           // type: message
  "imageUrl": "https://...",     // type: image
  "html": "<div>...</div>",      // type: html
  "items": [],                   // type: multi (carousel/grid)
  "duration": 5000,              // auto-advance milliseconds
  "transition": "fade|slide"
}
```

### E. Scheduling Fallback

**`dashboard/schedule`** - Brightness schedule if MQTT unavailable
```json
{
  "enabled": true,
  "schedule": [
    {"time": "06:00", "brightness": 80},
    {"time": "22:00", "brightness": 5},
    {"time": "08:00", "brightness": 100}
  ],
  "timezone": "Australia/Melbourne"
}
```

### F. Security & Management

- Optional basic auth for configuration screen
- Option to disable configuration UI entirely (hard-coded settings)
- Certificate pinning for MQTT over TLS
- Export/Import configuration via QR code or file

## Technical Specifications

### Platform
- **Target:** iOS 15.0+ / iPadOS 15.0+
- **Language:** Swift 5.7+
- **Framework:** SwiftUI
- **MQTT Library:** CocoaMQTT or Moscapsule

### Dependencies
- MQTT client library
- Foundation, SwiftUI, Combine
- Keychain for credential storage

### Configuration Storage
- UserDefaults for app settings
- Keychain for MQTT credentials
- Support for managed app configuration (MDM)

### Background Behavior
- Maintain MQTT connection while app is in foreground
- No background execution (kiosk stays in foreground)
- Handle interruptions (calls, notifications) gracefully

## Non-Functional Requirements

### Performance
- MQTT message processing: < 100ms latency
- Brightness transition: smooth 60fps animation
- Memory footprint: < 50MB steady state

### Reliability
- 99.9% uptime while device is powered and connected
- Automatic recovery from network interruptions
- No memory leaks during extended operation (7+ days)

### Testability
- Unit tests for MQTT message parsing
- UI tests for configuration flow
- Manual test plan for brightness control
- Mock MQTT broker for testing

## Deployment

### Distribution Options
1. **TestFlight:** For personal/testing use
2. **Enterprise Distribution:** For internal deployment fleet
3. **App Store:** If public release desired (less likely for kiosk use)

### Device Configuration
- Document Guided Access setup steps
- Provide MDM configuration profile template
- Include MQTT broker setup guide (Mosquitto example)

## Success Metrics

- App runs continuously for 7+ days without restart
- MQTT reconnection successful within 30 seconds of network restoration
- Brightness changes apply within 500ms of message receipt
- Zero crashes during 72-hour continuous operation test

## Future Considerations

- Multi-dashboard support (swipe between dashboards)
- Widget support for Home Screen
- Apple Watch companion for quick controls
- Integration with HomeKit accessories
- Screen recording/screenshot prevention for sensitive content
- Multi-language support
- Dark mode automatic switching based on brightness value

---

## Development Phases

**Phase 1 (MVP):**
- Basic MQTT connection with hardcoded settings
- `dashboard/content` (message only)
- `dashboard/brightness`
- Always-on screen functionality

**Phase 2:**
- Configuration UI
- Connection status indicators
- Auto-reconnect logic
- `dashboard/config` for styling

**Phase 3:**
- Health/heartbeat publishing
- Tap-to-wake feature
- Extended content types
- Scheduling fallback