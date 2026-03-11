//
//  AdaptiveCardView.swift
//  MQTT Dashboard
//
//  Created by Dennis Williams (Personal) on 5/2/2026.
//

import SwiftUI
import AdaptiveCards

struct AdaptiveCardView: UIViewRepresentable {
    let cardPayload: String
    let data: [String: Any]?
    var onAction: (([String: Any]) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator(onAction: onAction)
    }

    func makeUIView(context: Context) -> AdaptiveCardContainerView {
        let containerView = AdaptiveCardContainerView()
        containerView.backgroundColor = .clear
        return containerView
    }

    func updateUIView(_ uiView: AdaptiveCardContainerView, context: Context) {
        context.coordinator.onAction = onAction

        // Clear existing subviews
        uiView.subviews.forEach { $0.removeFromSuperview() }

        // Apply data binding to card template if we have data
        let processedPayload: String
        if let data = data {
            processedPayload = applyDataBinding(template: cardPayload, data: data)
        } else {
            processedPayload = cardPayload
        }

        // Parse and render the Adaptive Card
        let cardParseResult = ACOAdaptiveCard.fromJson(processedPayload)

        if let parseResult = cardParseResult, parseResult.isValid, let card = parseResult.card {
            let hostConfig = ACOHostConfig()

            // Register SF Symbol resolver for sfsymbol:// URLs in Image elements
            if let resolvers = ACOResourceResolvers() {
                resolvers.setResourceResolver(SFSymbolResourceResolver(), scheme: "sfsymbol")
                hostConfig?.resolvers = resolvers
            }

            // Use a reasonable width constraint, or available width if known
            let widthConstraint = uiView.bounds.width > 0 ? Float(uiView.bounds.width) : 400
            let renderResult = ACRRenderer.render(card, config: hostConfig, widthConstraint: widthConstraint)

            if let renderResult = renderResult, let cardView = renderResult.view {
                cardView.translatesAutoresizingMaskIntoConstraints = false
                cardView.acrActionDelegate = context.coordinator
                uiView.addSubview(cardView)

                NSLayoutConstraint.activate([
                    cardView.topAnchor.constraint(equalTo: uiView.topAnchor),
                    cardView.leadingAnchor.constraint(equalTo: uiView.leadingAnchor),
                    cardView.trailingAnchor.constraint(equalTo: uiView.trailingAnchor),
                    cardView.bottomAnchor.constraint(lessThanOrEqualTo: uiView.bottomAnchor)
                ])

                // Invalidate intrinsic content size to trigger layout
                uiView.invalidateIntrinsicContentSize()
            } else {
                print("❌ Failed to render Adaptive Card")
                showError(in: uiView, message: "Failed to render card")
            }
        } else {
            let errors = cardParseResult?.parseErrors ?? []
            print("❌ Failed to parse Adaptive Card: \(errors)")
            showError(in: uiView, message: "Failed to parse card")
        }
    }

    private func showError(in view: UIView, message: String) {
        let errorLabel = UILabel()
        errorLabel.text = message
        errorLabel.textColor = .red
        errorLabel.textAlignment = .center
        errorLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(errorLabel)

        NSLayoutConstraint.activate([
            errorLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            errorLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    private func applyDataBinding(template: String, data: [String: Any]) -> String {
        var result = template

        // Replace ${variable} patterns with actual data values
        for (key, value) in data {
            let pattern = "${\(key)}"

            // Convert value to string
            let valueString: String
            if let stringValue = value as? String {
                valueString = stringValue
            } else if let numberValue = value as? NSNumber {
                valueString = numberValue.stringValue
            } else if let boolValue = value as? Bool {
                valueString = boolValue ? "true" : "false"
            } else {
                valueString = "\(value)"
            }

            result = result.replacingOccurrences(of: pattern, with: valueString)
        }

        return result
    }

    // MARK: - Coordinator for handling card actions

    class Coordinator: NSObject, ACRActionDelegate {
        var onAction: (([String: Any]) -> Void)?

        init(onAction: (([String: Any]) -> Void)?) {
            self.onAction = onAction
        }

        func didFetchUserResponses(_ card: ACOAdaptiveCard, action: ACOBaseActionElement) {
            print("🔘 Action: \(action.title() ?? "unknown")")

            if let dataJson = action.data(),
               let jsonData = dataJson.data(using: .utf8),
               let dict = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] {
                print("📦 Action data: \(dict)")
                onAction?(dict)
            }
        }
    }
}

// Custom container view that properly reports its intrinsic content size
class AdaptiveCardContainerView: UIView {
    override var intrinsicContentSize: CGSize {
        // Return the size of the first subview (the card)
        if let cardView = subviews.first {
            let size = cardView.systemLayoutSizeFitting(
                CGSize(width: bounds.width > 0 ? bounds.width : UIView.layoutFittingCompressedSize.width,
                       height: UIView.layoutFittingCompressedSize.height),
                withHorizontalFittingPriority: .required,
                verticalFittingPriority: .fittingSizeLevel
            )
            return size
        }
        return CGSize(width: UIView.noIntrinsicMetric, height: UIView.noIntrinsicMetric)
    }
}
