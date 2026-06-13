import SwiftData
import SwiftUI

struct TransactionFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AuthViewModel.self) private var authViewModel

    @Query(filter: #Predicate<Category> { !$0.isDeleted }, sort: \Category.name)
    private var categories: [Category]

    @State private var amount = ""
    @State private var description = ""
    @State private var timestamp = Date.now
    @State private var selectedCategoryId: UUID?

    @FocusState private var focusedField: Field?

    private enum Field {
        case amount
    }

    private var parsedAmount: Double? {
        let normalized = amount
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !normalized.isEmpty else { return nil }
        return Double(normalized)
    }

    private var canSave: Bool {
        parsedAmount != nil && parsedAmount != 0.0 && userId != nil
    }

    private var isAmountNegative: Bool {
        amount.hasPrefix("-")
    }

    private var selectedCategory: Category? {
        guard let selectedCategoryId else { return nil }
        return categories.first { $0.id == selectedCategoryId }
    }

    private var userId: UUID? {
        authViewModel.resolvedUser?.id
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(String(localized: "Amount"), text: $amount)
                        .keyboardType(.decimalPad)
                        .focused($focusedField, equals: .amount)

                    TextField(String(localized: "Description"), text: $description)
                        .textInputAutocapitalization(.sentences)
                }

                Section {
                    DatePicker(
                        String(localized: "Date"),
                        selection: $timestamp,
                        displayedComponents: [.date, .hourAndMinute]
                    )

                    Picker(String(localized: "Category"), selection: $selectedCategoryId) {
                        Text(String(localized: "None")).tag(Optional<UUID>.none)

                        ForEach(categories, id: \.id) { category in
                            Text(category.name).tag(Optional(category.id))
                        }
                    }
                }
            }
            .navigationTitle(String(localized: "New transaction"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button() {
                        dismiss()
                    } label: {
                      Image(systemName: "xmark")
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button() {
                        save()
                    } label: {
                      Image(systemName: "checkmark")
                    }
                    .disabled(!canSave)
                    .buttonStyle(.borderedProminent)
                }

                ToolbarItem(placement: .keyboard) {
                    if focusedField == .amount {
                        Button {
                            toggleAmountSign()
                        } label: {
                            Image(systemName: isAmountNegative ? "plus" : "minus")
                            .frame(maxWidth: .infinity)
                            .contentShape(Rectangle())
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    private func toggleAmountSign() {
        let unsigned = amount
            .replacingOccurrences(of: "-", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        amount = amount.starts(with: "-") ? unsigned : "-\(unsigned)"
    }

    private func save() {
        guard let amount = parsedAmount,
              let userId else {
            return
        }

        let transaction = Transaction(
            userId: userId,
            amount: amount,
            timestamp: timestamp,
            description: description.isEmpty ? nil : description.trimmingCharacters(in: .whitespacesAndNewlines),
            category: selectedCategory
        )

        modelContext.insert(transaction)
        dismiss()
    }
}
