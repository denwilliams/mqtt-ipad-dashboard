//
//  SFSymbolResourceResolver.swift
//  MQTT Dashboard
//

import UIKit
import AdaptiveCards

/// Resolves `sfsymbol://` URLs to SF Symbol images for use in Adaptive Cards.
///
/// Usage in card JSON:
///   {"type": "Image", "url": "sfsymbol://thermometer.medium", "width": "20px"}
///   {"type": "Image", "url": "sfsymbol://lightbulb.fill?color=warning", "width": "20px"}
///
/// Supported color values:
///   - Semantic: good (green), warning (orange), attention (red), accent (blue)
///   - Hex: #FF5733
class SFSymbolResourceResolver: NSObject, ACOIResourceResolver {

    func resolveImageViewResource(_ url: URL) -> UIImageView? {
        guard let symbolName = url.host else { return nil }

        let config = UIImage.SymbolConfiguration(textStyle: .body)
        guard let image = UIImage(systemName: symbolName, withConfiguration: config) else {
            print("⚠️ SF Symbol not found: \(symbolName)")
            return nil
        }

        let imageView = UIImageView(image: image)
        imageView.contentMode = .scaleAspectFit

        if let color = parseColor(from: url) {
            imageView.tintColor = color
        } else {
            imageView.tintColor = .label
        }

        return imageView
    }

    private func parseColor(from url: URL) -> UIColor? {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let colorParam = components.queryItems?.first(where: { $0.name == "color" })?.value else {
            return nil
        }

        switch colorParam.lowercased() {
        case "good", "green":
            return .systemGreen
        case "warning", "orange":
            return .systemOrange
        case "attention", "red":
            return .systemRed
        case "accent", "blue":
            return .systemBlue
        default:
            return UIColor(hex: colorParam)
        }
    }
}

private extension UIColor {
    convenience init?(hex: String) {
        var hexString = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if hexString.hasPrefix("#") {
            hexString.removeFirst()
        }

        guard hexString.count == 6, let rgb = UInt64(hexString, radix: 16) else {
            return nil
        }

        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255.0,
            green: CGFloat((rgb >> 8) & 0xFF) / 255.0,
            blue: CGFloat(rgb & 0xFF) / 255.0,
            alpha: 1.0
        )
    }
}
