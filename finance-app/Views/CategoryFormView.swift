import SwiftData
import SwiftUI

struct CategoryFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AuthViewModel.self) private var authViewModel

    @State private var name = ""
    @State private var selectedColor: String? = "#FFFFFF"
    @State private var selectedIcon: String? = "banknote.fill"

    @FocusState private var focusedField: Field?

    private enum Field {
        case name
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        !trimmedName.isEmpty && userId != nil
    }

    private var userId: UUID? {
        authViewModel.resolvedUser?.id
    }

    var body: some View {
        NavigationStack {
            ScrollView(.vertical, showsIndicators: false) {
              VStack(spacing: 30) {
                CategoryIcon(color: Color(hex: selectedColor ?? "#FF6B6B"), icon: selectedIcon ?? "banknote.fill", size: 100)
                TextField(String(localized: "Name"), text: $name)
                    .multilineTextAlignment(.center)
                    .font(.title3.bold())
                    .textFieldStyle(.plain)
                    .focused($focusedField, equals: .name)
                    .submitLabel(.done)
                    .padding(.horizontal, 20)
                    .frame(height: 50)
                    .frame(maxWidth: .infinity)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(Capsule())
                ColorSection(selectedColor: $selectedColor)
                IconSection(selectedIcon: $selectedIcon, selectedColor: selectedColor)
                Spacer()
              }
            }.padding(.horizontal)
            .navigationTitle(String(localized: "New category"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        save()
                    } label: {
                        Image(systemName: "checkmark")
                    }
                    .disabled(!canSave)
                    .buttonStyle(.borderedProminent)
                }
            }
        }
    }

    private func save() {
        guard let userId else { return }

        let category = Category(
            userId: userId,
            name: trimmedName,
            color: selectedColor,
            icon: selectedIcon
        )

        modelContext.insert(category)
        dismiss()
    }
}
