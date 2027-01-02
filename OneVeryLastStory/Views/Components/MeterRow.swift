import SwiftUI

/// A layer or a pool: its name, what's left
/// as a number, and a bar of the same,
/// orange when it's low.
struct MeterRow: View {
  @ScaledMetric private var height = 8.0

  let meter: Meter

  init(meter: Meter) {
    self.meter = meter
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      LabeledContent(
        meter.name, value: meter.label
      )
      .monospacedDigit()
      Capsule()
        .fill(.quaternary)
        .overlay(alignment: .leading) {
          left
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
  }

  private var left: some View {
    GeometryReader { space in
      Capsule()
        .fill(
          meter.isLow
            ? Color.orange
            : Color.accentColor
        )
        .frame(
          width: space.size.width
            * meter.share
        )
    }
  }
}
