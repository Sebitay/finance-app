import SwiftUI

struct TransactionAmount: View {
    let transactions: [Transaction]

    private var total: Double {
        transactions.reduce(0) { $0 + $1.amount }
    }

    private var amountColor: Color {
        if total < 0 {
            .red
        } else if total > 0 {
            .green
        } else {
            .primary
        }
    }

    var body: some View {
        Text(CurrencyFormatter.format(total))
            .font(.system(size: 50, weight: .bold))
            .foregroundStyle(amountColor)
    }
}
