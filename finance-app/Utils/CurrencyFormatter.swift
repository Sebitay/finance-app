import Foundation

enum CurrencyFormatter {
    static func format(_ amount: Double, code: String = "CLP") -> String {
        let formatted = abs(amount).formatted(.currency(code: code))
        return amount < 0 ? "-\(formatted)" : formatted
    }
}
