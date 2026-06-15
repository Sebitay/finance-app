import SwiftUI

struct IconSection: View {
    @Binding var selectedIcon: String?
    var selectedColor: String?

    private let iconOptions: [String] = [
        "cart.fill", "bag.fill", "basket.fill", "creditcard.fill", "banknote.fill",
        "dollarsign.circle.fill", "house.fill", "car.fill", "fuelpump.fill", "bus.fill", 
        "tram.fill", "airplane", "fork.knife", "cup.and.saucer.fill", "takeoutbag.and.cup.and.straw", 
        "wineglass.fill", "pills.fill", "cross.case.fill", "heart.text.square.fill", "pawprint.fill",
        "tshirt.fill", "shoe.fill", "display", "iphone", "wifi", "bolt.fill", "drop.fill",  "flame.fill", 
        "tv.fill", "gamecontroller.fill", "ticket.fill", "music.note", "book.fill", "graduationcap.fill", 
        "dumbbell.fill", "figure.run", "scissors", "sparkles", "gift.fill", 
        "party.popper.fill", "briefcase.fill", "wrench.and.screwdriver.fill"
    ]

    private let circleSize: CGFloat = 40
    private let spacing: CGFloat = 14

    var body: some View {
      FlowLayout(spacing: spacing) {
        ForEach(iconOptions, id: \.self) { icon in
          CategoryIcon(color: Color(hex: selectedIcon == icon ? selectedColor ?? "#FFFFFF" : "#FFFFFF"), icon: icon, size: circleSize)
          .onTapGesture {
            selectedIcon = icon
          }
          .overlay {
            if selectedIcon == icon {
              Circle()
                .strokeBorder(Color.accentColor, lineWidth: 2)
                .frame(width: circleSize + 6 , height: circleSize + 6)
            }
          }
        }
      }
    }
}