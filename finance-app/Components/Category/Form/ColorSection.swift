import SwiftUI

struct ColorSection: View {
    @Binding var selectedColor: String?

    private let colorOptions: [String] = ["#C25680", "#FE4B4D", "#DB88CF", "#F79A9A", "#DE9D85",
                                          "#FEA15D", "#16C58C", "#38C7F7", "#4274E2", "#83A2C7", "#9AA2FB", "#8E7EE5", "#FFFFFF"]

    private var pickerBinding: Binding<Color> {
        Binding(
            get: { Color(hex: selectedColor ?? "#FFFFFF") },
            set: { selectedColor = $0.toHex() }
        )
    }

    private let circleSize: CGFloat = 40
    private let spacing: CGFloat = 14

    var body: some View {
        FlowLayout(spacing: spacing) {
            ForEach(colorOptions, id: \.self) { hex in
                Circle()
                    .fill(Color(hex: hex))
                    .frame(width: circleSize, height: circleSize)
                    .onTapGesture {
                      if selectedColor == hex {
                        selectedColor = nil
                      } else {
                        selectedColor = hex
                      }
                    }.overlay {
                        if selectedColor == hex {
                            Circle()
                                .fill(Color(hex: hex))
                                .strokeBorder(Color(.systemBackground), lineWidth: 3)
                                .frame(width: circleSize - 8, height: circleSize - 8)
                                
                        }
                    }
              }
              ColorPicker("Category Color", selection: pickerBinding, supportsOpacity: false)
                  .colorPickerWheelFrame(width: circleSize, height: circleSize)
                  .labelsHidden()
        }
    }
}
