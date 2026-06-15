import SwiftUI

private struct ColorPickerSizeModifier: ViewModifier {
    let width: CGFloat
    let height: CGFloat
    
    @State private var systemSize: CGSize?
    
    private var scale: CGSize {
        guard let systemSize else { return CGSize(width: 1, height: 1) }
        
        return CGSize(
            width: width / systemSize.width,
            height: height / systemSize.height
        )
    }
    
    func body(content: Content) -> some View {
        return content
            .scaleEffect(scale)
            .overlay {
                GeometryReader { geometry in
                    Color.clear
                        .preference(key: SystemSizeKey.self, value: geometry.size)
                }
            }
            .onPreferenceChange(SystemSizeKey.self) { [$systemSize] height in
                $systemSize.wrappedValue = height
            }
            .frame(width: width, height: height)
    }
}

private struct SystemSizeKey: PreferenceKey {
    static let defaultValue: CGSize = .zero
    static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        value = nextValue()
    }
}

extension View {
    func colorPickerWheelFrame(width: CGFloat, height: CGFloat) -> some View {
        modifier(ColorPickerSizeModifier(width: width, height: height))
    }
}
