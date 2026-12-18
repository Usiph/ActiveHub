//
//  ActionButtonStyle.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI


struct MainButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.textInverse)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.brandAccent.opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4),
                        in: .rect(cornerRadius: 14))
    }
}

struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.brandPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(configuration.isPressed ? Theme.brandTintSoft : Theme.bgCard, in: .rect(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Theme.border, lineWidth: 1)
            )
    }
}

extension ButtonStyle where Self == MainButtonStyle {
    static var main: MainButtonStyle { MainButtonStyle() }
}

extension ButtonStyle where Self == OutlineButtonStyle {
    static var outline: OutlineButtonStyle { OutlineButtonStyle() }
}

#Preview {
    VStack {
        Button("Main button") {}.buttonStyle(.main)
        Button("Second button") {}.buttonStyle(.outline)
    }
    .padding()
    .background(Theme.bgScreen)
}
