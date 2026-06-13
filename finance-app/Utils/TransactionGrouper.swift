import Foundation

enum TransactionDateSection: CaseIterable {
    case today
    case last7Days
    case last30Days
    case older

    var localizedTitle: String {
        switch self {
        case .today:
            return String(localized: "Today")
        case .last7Days:
            return String(localized: "Last 7 days")
        case .last30Days:
            return String(localized: "Last 30 days")
        case .older:
            return String(localized: "Older")
        }
    }
}

struct TransactionSectionGroup: Identifiable {
    let section: TransactionDateSection
    let transactions: [Transaction]

    var id: TransactionDateSection { section }
}

enum TransactionGrouper {
    static func group(
        _ transactions: [Transaction],
        calendar: Calendar = .current,
        now: Date = .now
    ) -> [TransactionSectionGroup] {
        let startOfToday = calendar.startOfDay(for: now)
        let startOfLast7Days = calendar.date(byAdding: .day, value: -7, to: startOfToday)!
        let startOfLast30Days = calendar.date(byAdding: .day, value: -30, to: startOfToday)!

        var buckets: [TransactionDateSection: [Transaction]] = [
            .today: [],
            .last7Days: [],
            .last30Days: [],
            .older: []
        ]

        for transaction in transactions {
            let date = transaction.timestamp

            if date >= startOfToday {
                buckets[.today, default: []].append(transaction)
            } else if date >= startOfLast7Days {
                buckets[.last7Days, default: []].append(transaction)
            } else if date >= startOfLast30Days {
                buckets[.last30Days, default: []].append(transaction)
            } else {
                buckets[.older, default: []].append(transaction)
            }
        }

        return TransactionDateSection.allCases.compactMap { section in
            let sectionTransactions = buckets[section, default: []]
            guard !sectionTransactions.isEmpty else { return nil }
            return TransactionSectionGroup(
                section: section,
                transactions: sectionTransactions.sorted { $0.timestamp > $1.timestamp }
            )
        }
    }
}
