import Foundation

public struct RenderedClockSnapshot: Equatable {
    public let timeText: String
    public let amPmText: String?
    public let weekdayText: String
    public let shortDateText: String
    public let dateText: String?
    public let timezoneBadge: String?
    public let hourAngle: Double   // Radians clockwise from 12 o'clock
    public let minuteAngle: Double
    public let secondAngle: Double
}

public enum ClockFormatter {
    public static func resolveTimeZone(_ identifier: String) -> TimeZone {
        if identifier.isEmpty || identifier.lowercased() == "system" {
            return .current
        }
        return TimeZone(identifier: identifier) ?? .current
    }

    public static func format(date: Date, settings: ClockSettings, locale: Locale = .current) -> RenderedClockSnapshot {
        let tz = resolveTimeZone(settings.timezone)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz

        let components = calendar.dateComponents([.hour, .minute, .second, .nanosecond], from: date)
        let hour24 = components.hour ?? 0
        let minute = components.minute ?? 0
        let second = components.second ?? 0

        let timeText: String
        let amPmText: String?
        if settings.use24Hour {
            amPmText = nil
            if settings.showSeconds {
                timeText = String(format: "%02d:%02d:%02d", hour24, minute, second)
            } else {
                timeText = String(format: "%02d:%02d", hour24, minute)
            }
        } else {
            let hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12
            amPmText = settings.showAmPm ? (hour24 >= 12 ? "PM" : "AM") : nil
            if settings.showSeconds {
                timeText = String(format: "%d:%02d:%02d", hour12, minute, second)
            } else {
                timeText = String(format: "%d:%02d", hour12, minute)
            }
        }

        var dateText: String? = nil
        if settings.showDate || settings.showDay {
            let pattern = resolvedDatePattern(settings: settings)
            if !pattern.isEmpty {
                let df = DateFormatter()
                df.locale = locale
                df.timeZone = tz
                df.dateFormat = pattern
                dateText = df.string(from: date)
            }
        }

        let timezoneBadge: String? = settings.showTimezone
            ? (tz.abbreviation(for: date) ?? tz.identifier)
            : nil

        let weekdayDf = DateFormatter()
        weekdayDf.locale = locale
        weekdayDf.timeZone = tz
        weekdayDf.dateFormat = "EEEE"
        let weekdayText = weekdayDf.string(from: date).uppercased()

        let shortDateDf = DateFormatter()
        shortDateDf.locale = locale
        shortDateDf.timeZone = tz
        shortDateDf.dateFormat = "d MMMM, yyyy."
        let shortDateText = shortDateDf.string(from: date).uppercased()

        let exactSecond = Double(second)
        let exactMinute = Double(minute) + exactSecond / 60.0
        let exactHour = Double(hour24 % 12) + exactMinute / 60.0

        return RenderedClockSnapshot(
            timeText: timeText,
            amPmText: amPmText,
            weekdayText: weekdayText,
            shortDateText: shortDateText,
            dateText: dateText,
            timezoneBadge: timezoneBadge,
            hourAngle: (exactHour / 12.0) * 2.0 * Double.pi,
            minuteAngle: (exactMinute / 60.0) * 2.0 * Double.pi,
            secondAngle: (exactSecond / 60.0) * 2.0 * Double.pi
        )
    }

    /// Computes exact interval until the next wall-clock second or minute boundary.
    public static func nextTickDelay(from date: Date, showSeconds: Bool) -> TimeInterval {
        let timestamp = date.timeIntervalSince1970
        if showSeconds {
            let frac = timestamp - floor(timestamp)
            return max(0.02, 1.0 - frac + 0.002)
        } else {
            let intoMinute = timestamp.truncatingRemainder(dividingBy: 60.0)
            return max(0.05, 60.0 - intoMinute + 0.005)
        }
    }

    private static func resolvedDatePattern(settings: ClockSettings) -> String {
        let raw = settings.dateFormat.trimmingCharacters(in: .whitespacesAndNewlines)
        if !raw.isEmpty {
            if settings.showDay && settings.showDate {
                return raw
            }
            if settings.showDay && !settings.showDate {
                return "EEEE"
            }
            if !settings.showDay && settings.showDate {
                let stripped = raw
                    .replacingOccurrences(of: "EEEE, ", with: "")
                    .replacingOccurrences(of: "EEE, ", with: "")
                    .replacingOccurrences(of: "EEEE ", with: "")
                    .replacingOccurrences(of: "EEE ", with: "")
                    .replacingOccurrences(of: "EEEE", with: "")
                    .replacingOccurrences(of: "EEE", with: "")
                    .trimmingCharacters(in: CharacterSet(charactersIn: " ,·-"))
                return stripped.isEmpty ? "MMMM d, yyyy" : stripped
            }
        }
        if settings.showDay && settings.showDate { return "EEEE, MMMM d, yyyy" }
        if settings.showDay { return "EEEE" }
        if settings.showDate { return "MMMM d, yyyy" }
        return ""
    }
}
