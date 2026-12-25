//
//  SplashView.swift
//  ActiveHub
//
//  Created by BP-36-215-01 on 24/12/2026.
//

import SwiftUI

// The start-up screen. Shown while the app checks the saved session.
// The logo pops in with pulse rings, the name fades in, the tagline appears word by word
// and a bar fills along the bottom.
struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var logoBump = false
    @State private var pulse = false
    @State private var nameShown = false
    @State private var wordsShown = 0
    @State private var barFilled = false

    private let words = ["Move.", "Fuel.", "Connect."]

    var body: some View {
        ZStack {
            // The logo sits in the exact centre, where the launch screen shows it,
            // so the hand-over from the launch screen is seamless.
            ZStack {
                if !reduceMotion {
                    ForEach(0..<2, id: \.self) { index in
                        Circle()
                            .stroke(Theme.brandPrimary.opacity(0.35), lineWidth: 3)
                            .frame(width: 150, height: 150)
                            .scaleEffect(pulse ? 2.2 : 1)
                            .opacity(pulse ? 0 : 0.9)
                            .animation(
                                .easeOut(duration: 1.8)
                                    .repeatForever(autoreverses: false)
                                    .delay(Double(index) * 0.9),
                                value: pulse
                            )
                    }
                }

                LogoView(size: 150)
                    .scaleEffect(logoBump ? 1.08 : 1)
            }

            VStack(spacing: 12) {
                Text("ActiveHub")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Theme.textPrimary)
                    .opacity(nameShown ? 1 : 0)
                    .offset(y: nameShown ? 0 : 12)

                HStack(spacing: 6) {
                    ForEach(words.indices, id: \.self) { index in
                        Text(words[index])
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(Theme.brandPrimary)
                            .opacity(wordsShown > index ? 1 : 0)
                            .offset(y: wordsShown > index ? 0 : 8)
                    }
                }
            }
            .offset(y: 160)

            // A bar that fills, instead of a spinner
            VStack {
                Spacer()
                Capsule()
                    .fill(Theme.brandTintSoft)
                    .frame(width: 160, height: 6)
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(Theme.brandPrimary)
                            .frame(width: barFilled ? 160 : 0, height: 6)
                    }
                    .padding(.bottom, 48)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bgScreen)
        .task { await play() }
    }

    private func play() async {
        let duration = reduceMotion ? 0.01 : 1.0
        withAnimation(.spring(response: 0.5, dampingFraction: 0.5)) { logoBump = true }
        pulse = true
        withAnimation(.easeOut(duration: 2.2 * duration)) { barFilled = true }

        try? await Task.sleep(for: .seconds(0.5 * duration))
        withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { logoBump = false }
        withAnimation(.easeOut(duration: 0.5)) { nameShown = true }

        for index in 1...words.count {
            try? await Task.sleep(for: .seconds(0.3 * duration))
            withAnimation(.easeOut(duration: 0.35)) { wordsShown = index }
        }
    }
}
