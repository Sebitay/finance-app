import SwiftUI

struct CategoryView: View {
    @State private var isShowingCategoryForm = false

    var body: some View {
        NavigationStack {
          ZStack {
            AppBackground()
          }
            .navigationTitle("Categories")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
              ToolbarItem(placement: .navigationBarTrailing) {
                  Button {
                      isShowingCategoryForm = true
                  } label: {
                      Image(systemName: "plus")
                  }
              }
            }
            .sheet(isPresented: $isShowingCategoryForm) {
                CategoryFormView()
            }
        }
    }
}