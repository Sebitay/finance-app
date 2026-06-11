import Foundation
import SwiftData

@Model
final class Transaction {
    @Attribute(.unique) var id: UUID
    var userId: UUID
    var amount: Double
    var timestamp: Date
    var transactionDescription: String
    var updatedAt: Date
    var isDeleted: Bool
    var isSynced: Bool

    var category: Category?

    init(
        id: UUID = UUID(),
        userId: UUID,
        amount: Double,
        timestamp: Date,
        description: String,
        category: Category? = nil,
        updatedAt: Date = .now,
        isDeleted: Bool = false
    ) {
        self.id = id
        self.userId = userId
        self.amount = amount
        self.timestamp = timestamp
        self.transactionDescription = description
        self.category = category
        self.updatedAt = updatedAt
        self.isDeleted = isDeleted
        self.isSynced = false
    }
}
