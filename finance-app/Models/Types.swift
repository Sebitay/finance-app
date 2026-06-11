import SwiftUI

enum TimeRange: String, CaseIterable, Identifiable {
        case week, month, year
        var id: Self { self }

        var localizedName: String {
            switch self {
            case .week:
                return String(localized: "Week")
            case .month:
                return String(localized: "Month")
            case .year:
                return String(localized: "Year")
            }
        }
    }