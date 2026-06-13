import SwiftData
import SwiftUI

struct TransactionView: View {

    @Query(
        filter: #Predicate<Transaction> { !$0.isDeleted },
        sort: \Transaction.timestamp,
        order: .reverse
    )
    private var transactions: [Transaction]

    @State private var timeRange: TimeRange = .week
    @State private var isShowingTransactionForm = false

    private var filteredTransactions: [Transaction] {
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: .now)

        let cutoff: Date
        switch timeRange {
        case .week:
            cutoff = calendar.date(byAdding: .day, value: -7, to: startOfToday)!
        case .month:
            cutoff = calendar.date(byAdding: .day, value: -30, to: startOfToday)!
        case .year:
            cutoff = calendar.date(byAdding: .year, value: -1, to: startOfToday)!
        }

        return transactions.filter { $0.timestamp >= cutoff }
    }

    var body: some View {
        NavigationStack {
          ZStack {
            AppBackground()
            VStack(spacing: 16) {
              TransactionList(transactions: filteredTransactions, timeRange: $timeRange)
            }
          }
            .navigationTitle("Transactions")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
              ToolbarItem(placement: .navigationBarTrailing) {
                  Button {
                      isShowingTransactionForm = true
                  } label: {
                      Image(systemName: "plus")
                  }
              }
            }
            .sheet(isPresented: $isShowingTransactionForm) {
                TransactionFormView()
            }
        }
    }
}