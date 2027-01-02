import SwiftUI

/// An item: its name, with how many if
/// there's more than one, the note on it,
/// then in small print where it is if it's
/// out of the pack, what it weighs and what
/// it lets them carry.
struct ItemRow: View {
  let stack: Stack

  init(stack: Stack) {
    self.stack = stack
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack(
        alignment: .firstTextBaseline
      ) {
        Text(stack.name)
          .fontWeight(.medium)
          .fullWidth(.leading)
        if stack.count > 1 {
          count
        }
      }
      if let note = stack.note {
        Text(note)
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      if !facts.isEmpty {
        smallPrint
      }
    }
    .padding(.vertical, 2)
  }

  private var count: some View {
    Text("×\(stack.count)")
      .font(.subheadline)
      .fontWeight(.semibold)
      .monospacedDigit()
      .padding(.horizontal, 8)
      .padding(.vertical, 2)
      .background(.quaternary, in: .capsule)
      .fixedSize()
  }

  /// Side by side, or one under the other
  /// if that's too wide.
  private var smallPrint: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: 12) { rows }
      VStack(
        alignment: .leading, spacing: 2
      ) { rows }
    }
    .font(.footnote)
    .foregroundStyle(.secondary)
  }

  private var rows: some View {
    ForEach(facts, id: \.symbol) { fact in
      HStack(spacing: 4) {
        Image(systemName: fact.symbol)
          .accessibilityHidden(true)
        Text(fact.text)
      }
    }
  }

  private var facts: [StackFact] {
    stack.facts
  }
}
