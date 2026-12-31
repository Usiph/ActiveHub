//
//  ActionButtonStyle.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// The main button: orange with white text and a darker "lip" underneath.
// When it is pressed it sinks onto the lip, like a real key. It is the one bold thing on a screen.
struct MainButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let lip: CGFloat = 3

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous)
        let pressed = configuration.isPressed

        configuration.label
            .font(.headline.weight(.bold))
            .foregroundStyle(Theme.textInverse)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.brandGradient, in: shape)
            // a thin light edge along the top
            .overlay(
                shape.strokeBorder(
                    LinearGradient(colors: [.white.opacity(0.35), .clear], startPoint: .top, endPoint: .center),
                    lineWidth: 1
                )
            )
            .offset(y: pressed ? lip : 0)
            .padding(.bottom, lip)
            .background { shape.fill(Theme.brandLip).padding(.top, lip) }
            .opacity(isEnabled ? 1 : 0.45)
            .animation(reduceMotion ? nil : .snappy(duration: 0.12), value: pressed)
            .contentShape(shape)
    }
}

// The second button: a card-coloured button with an orange outline.
struct OutlineButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous)
        let pressed = configuration.isPressed

        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundStyle(Theme.brandPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(pressed ? Theme.brandTint : Theme.bgCard, in: shape)
            .overlay(shape.strokeBorder(Theme.brandPrimary.opacity(0.6), lineWidth: 1.5))
            .padding(.bottom, 3)        // same height as the main button
            .scaleEffect(pressed && !reduceMotion ? 0.98 : 1)
            .opacity(isEnabled ? 1 : 0.45)
            .animation(reduceMotion ? nil : .snappy(duration: 0.12), value: pressed)
            .contentShape(shape)
    }
}

extension ButtonStyle where Self == MainButtonStyle {
    static var main: MainButtonStyle { MainButtonStyle() }
}

extension ButtonStyle where Self == OutlineButtonStyle {
    static var outline: OutlineButtonStyle { OutlineButtonStyle() }
}

#Preview("Light") {
    VStack(spacing: 14) {
        Button("Main button") {}.buttonStyle(.main)
        Button("Second button") {}.buttonStyle(.outline)
        Button("Disabled button") {}.buttonStyle(.main).disabled(true)
    }
    .padding()
    .background(Theme.bgScreen)
}

#Preview("Dark") {
    VStack(spacing: 14) {
        Button("Main button") {}.buttonStyle(.main)
        Button("Second button") {}.buttonStyle(.outline)
        Button("Disabled button") {}.buttonStyle(.main).disabled(true)
    }
    .padding()
    .background(Theme.bgScreen)
    .preferredColorScheme(.dark)
}
