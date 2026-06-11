import SwiftUI

struct TransactionView: View {

    @State private var timeRange: TimeRange = .week
    @State private var isShowingTransactionForm = false

    var body: some View {
        NavigationStack {
          ZStack {
            AppBackground()
            VStack {
              TimeRangePicker(selection: $timeRange)
            }.padding()
          }
            .navigationTitle("Transactions")
            .navigationBarTitleDisplayMode(.automatic)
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