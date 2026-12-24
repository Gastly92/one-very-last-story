import SwiftUI

/// An item: its name, where it is if it's
/// out of the pack, what's known about it
/// (its note, what it weighs and lets them
/// carry), and how many, which stays
/// beside the name however long the rest
/// runs.
struct ItemRow: View {
  let stack: Stack

  var body: some View {
    HStack(alignment: .firstTextBaseline) {
      VStack(
        alignment: .leading, spacing: 2
      ) {
        Text(stack.name)
        details
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
      .fullWidth(.leading)
      Text(stack.count, format: .number)
        .foregroundStyle(.secondary)
        .fixedSize()
    }
  }

  @ViewBuilder
  private var details: some View {
    if let place = stack.place {
      Text(place)
    }
    if let note = stack.note {
      Text(note)
    }
    if let heft = stack.heft {
      fact(heft, "scalemass")
    }
    if let bonus = stack.bonus {
      fact(bonus, "bag")
    }
  }

  /// A line about an item, after its icon.
  private func fact(
    _ text: String,
    _ symbol: String
  ) -> some View {
    HStack(spacing: 4) {
      Image(systemName: symbol)
        .accessibilityHidden(true)
      Text(text)
    }
  }
}
