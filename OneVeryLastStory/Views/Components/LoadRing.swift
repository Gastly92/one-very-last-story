import SwiftUI

/// What the character carries against what
/// they can: a ring that fills up, with the
/// number in it, and orange once it's too
/// much.
struct LoadRing: View {
  /// The ring's most, so large text leaves
  /// room for the rest of the screen.
  private static let widest = 220.0

  @ScaledMetric private var size = 132.0
  @ScaledMetric(relativeTo: .largeTitle)
  private var digits = 34.0

  private let save: Save
  private let room: Double
  /// What VoiceOver reads: both numbers,
  /// and whether it's too much.
  private let label: String

  init(
    save: Save, room: Double, label: String
  ) {
    self.save = save
    self.room = room
    self.label = label
  }

  var body: some View {
    VStack(spacing: 12) {
      ZStack {
        ring
        count
      }
      .frame(width: width, height: width)
      Text(save.loadTitle)
        .font(.subheadline)
        .foregroundStyle(.secondary)
    }
    .fullWidth()
    .padding(.vertical, 8)
    // It would start under the text.
    .listRowSeparator(.hidden)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text("Load"))
    .accessibilityValue(Text(label))
  }

  private var width: CGFloat {
    min(size, Self.widest)
  }

  private var color: Color {
    save.isEncumbered
      ? .orange : .accentColor
  }

  private var ring: some View {
    ZStack {
      Circle()
        .stroke(
          color.opacity(0.2), lineWidth: 12
        )
      Circle()
        .trim(from: 0, to: save.burden)
        .stroke(
          color,
          style: StrokeStyle(
            lineWidth: 12, lineCap: .round
          )
        )
        .rotationEffect(.degrees(-90))
    }
    .padding(6)
  }

  private var count: some View {
    VStack(spacing: 0) {
      Text(save.load.shown)
        .font(
          .system(
            size: digits,
            weight: .bold,
            design: .rounded
          )
        )
        .monospacedDigit()
      Text("of \(room.shown)")
        .font(.subheadline)
        .foregroundStyle(.secondary)
    }
    .lineLimit(1)
    .minimumScaleFactor(0.5)
    .padding(.horizontal, 20)
  }
}
