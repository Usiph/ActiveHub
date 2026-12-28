import Combine
import SwiftUI

/// Sun to Sat day picker at the top of the schedule.
struct WeekStripView: View {
    let dates: [Date]
    let selectedDate: Date
    let calendar: Calendar
    let onSelect: (Date) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(dates, id: \.self) { date in
                let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
                let isToday = calendar.isDateInToday(date)
                let weekday = Weekday(date: date, calendar: calendar)

                Button {
                    onSelect(date)
                } label: {
                    VStack(spacing: 4) {
                        Text(weekday.shortName)
                            .font(.caption.weight(.semibold))
                        Text("\(calendar.component(.day, from: date))")
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .foregroundStyle(isSelected ? WSTheme.textInverse : WSTheme.textPrimary)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(isSelected ? WSTheme.brandPrimary : WSTheme.card)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(isSelected ? Color.clear : (isToday ? WSTheme.brandPrimary : WSTheme.border),
                                    lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(weekday.name) \(calendar.component(.day, from: date))\(isToday ? ", today" : "")")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}
