import SwiftUI

// the (i) next to a sleep field: explains that 7.5 means 7 h 30 min, not 7:50
struct SleepGuideButton: View {
    @State private var showGuide = false

    var body: some View {
        Button {
            showGuide = true
        } label: {
            Image(systemName: "info.circle")
                .foregroundStyle(Theme.brandPrimary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("How sleep hours work")
        .sheet(isPresented: $showGuide) {
            SleepGuideView()
                .presentationDetents([.medium, .large])
        }
    }
}

struct SleepGuideView: View {
    @Environment(\.dismiss) private var dismiss
    @ScaledMetric private var iconSize = 52.0

    // the examples: what you type and what it means
    private let examples: [Double] = [7, 7.25, 7.5, 7.75]
    // one hour cut in quarters, for the bar
    private let quarters: [(part: String, minutes: Int)] = [(".25", 15), (".5", 30), (".75", 45), ("1", 60)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    hourBar
                    examplesGrid
                    warningCard
                    savedNote
                }
                .padding(Theme.screenPadding)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.bgScreen)
            .navigationTitle("Sleep hours")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    // MARK: - Parts

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: "moon.stars.fill")
                .font(.title2)
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: iconSize, height: iconSize)
                .background(Theme.brandTint, in: .circle)
            VStack(alignment: .leading, spacing: 4) {
                Text("How sleep hours work")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text("The number after the dot is part of an hour, not minutes.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    // one hour split in 4: .25 = 15 min, .5 = 30 min ...
    private var hourBar: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("One hour")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
            HStack(spacing: 4) {
                ForEach(quarters, id: \.part) { quarter in
                    VStack(spacing: 6) {
                        Text(quarter.part)
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(Theme.textInverse)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Theme.brandAccent.opacity(0.45 + Double(quarter.minutes) / 120),
                                        in: .rect(cornerRadius: 8))
                        Text("\(quarter.minutes) min")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }
        }
        .padding(14)
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Quarter of an hour is point 25, half is point 5, three quarters is point 75")
    }

    private var examplesGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("You type → it means")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(examples, id: \.self) { hours in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(SleepFormat.number(hours))
                            .font(.title2.weight(.bold).monospacedDigit())
                            .foregroundStyle(Theme.brandPrimary)
                        Text(SleepFormat.hoursAndMinutes(hours))
                            .font(.subheadline)
                            .foregroundStyle(Theme.textPrimary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    // the common mistake, in a soft yellow so it reads as a heads-up, not an error
    private var warningCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.title3)
                .foregroundStyle(Theme.warning)
            VStack(alignment: .leading, spacing: 4) {
                Text("Careful with 7.30")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text("It means \(SleepFormat.hoursAndMinutes(7.3)), not 7 h 30 min. For 7 h 30 min, type 7.5.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.warning.opacity(0.14), in: .rect(cornerRadius: Theme.cornerRadius))
        .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadius).stroke(Theme.warning.opacity(0.45)))
        .accessibilityElement(children: .combine)
    }

    private var savedNote: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.seal.fill")
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: 32, height: 32)
                .background(Theme.brandTint, in: .circle)
            Text("What you type is saved exactly. Screens show up to 2 decimals, so 7.333 shows as 7.33 h.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
    }
}

#Preview {
    SleepGuideView()
}
