import SwiftUI

struct TransactionRow: View {
    let transaction: Transaction

    private var amountColor: Color {
        transaction.amount < 0 ? .primary : .green
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(transaction.desc)
                    .font(.body)
                    .lineLimit(1)

                Text(transaction.category?.name ?? "Uncategorized")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(CurrencyFormatter.format(transaction.amount))
                    .font(.body.weight(.medium))
                    .foregroundStyle(amountColor)

                Text(transaction.timestamp, format: .dateTime.day().month().hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
