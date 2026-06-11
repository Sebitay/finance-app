import SwiftUI

struct TimeRangePicker: View {
    @Binding var selection: TimeRange

    var body: some View {
        Picker("Time range", selection: $selection) {
            ForEach(TimeRange.allCases) { range in
                Text(range.localizedName).tag(range)
            }
        }
        .pickerStyle(.palette)
    }
}
