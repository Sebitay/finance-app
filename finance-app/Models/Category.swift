import Foundation
import SwiftData
import SwiftUI

@Model
final class Category {
    @Attribute(.unique) var id: UUID
    var userId: UUID
    var name: String
    var color: String?
    var icon: String?
    var updatedAt: Date
    var isDeleted: Bool
    var isSynced: Bool

    @Relationship(deleteRule: .nullify, inverse: \Transaction.category)
    var transactions: [Transaction]?

    init(
        id: UUID = UUID(),
        userId: UUID,
        name: String,
        color: String? = nil,
        icon: String? = nil,
        updatedAt: Date = .now,
        isDeleted: Bool = false
    ) {
        self.id = id
        self.userId = userId
        self.name = name
        self.color = color
        self.icon = icon
        self.updatedAt = updatedAt
        self.isDeleted = isDeleted
        self.isSynced = false
    }
}

extension Category {
    var colorValue: Color? {
        guard let color else { return nil }
        return Color.fromHex(color)
    }

    func resolvedColor(fallback: Color = .secondary) -> Color {
        colorValue ?? fallback
    }
}
