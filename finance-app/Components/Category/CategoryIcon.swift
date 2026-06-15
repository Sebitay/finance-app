import SwiftUI

struct CategoryIcon: View {
    let color: Color
    let icon: String
    let size: CGFloat

    init(color: Color, icon: String, size: CGFloat = 36) {
        self.color = color
        self.icon = icon
        self.size = size
    }

    init(category: Category, size: CGFloat = 36) {
        self.color = category.resolvedColor()
        self.icon = category.icon ?? "banknote.fill"
        self.size = size
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.2))
            Image(systemName: icon)
                .foregroundStyle(color)
                .font(.system(size: size * 0.5))
        }
        .frame(width: size, height: size)
    }
}