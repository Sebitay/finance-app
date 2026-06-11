import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            TabScreen { TransactionView() }
                .tabItem {
                    Label("Transactions", systemImage: "list.bullet")
                }

            TabScreen { CategoryView() }
                .tabItem {
                    Label("Categories", systemImage: "folder")
                }

            TabScreen { StatsView() }
                .tabItem {
                    Label("Statistics", systemImage: "chart.bar")
                }
        }
    }
}
