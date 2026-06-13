import SwiftUI

struct TransactionList: View {
    let transactions: [Transaction]
    @Binding var timeRange: TimeRange

    private var sections: [TransactionSectionGroup] {
        TransactionGrouper.group(transactions)
    }

    var body: some View {
        List {
            Section {
                VStack {
                    TransactionAmount(transactions: transactions)
                      .padding()
                      .padding(.bottom, 10)
                    TimeRangePicker(selection: $timeRange)
                }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }

            Section {
                if sections.isEmpty {
                    ContentUnavailableView(
                        String(localized: "No transactions"),
                        systemImage: "list.bullet.rectangle",
                        description: Text(String(localized: "Transactions will appear here"))
                    )
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .padding(.top, 60)
                }
            }

            ForEach(sections) { section in
                Section(header: Text(section.section.localizedTitle)) {
                    ForEach(section.transactions) { transaction in
                        TransactionRow(transaction: transaction)
                    }
                }
            }
        }.scrollContentBackground(.hidden)
    }
}