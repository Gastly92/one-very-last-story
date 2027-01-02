import SwiftUI

/// One line of the story: what happened,
/// what the player did, a change in small
/// print, or a roll, harm or a fall as a
/// card, which reads out as the line.
struct StoryLine: View {
  let line: Line
  /// The row's least height.
  let height: CGFloat
  /// Which cards are new, and roll in.
  let cards: FreshCards

  var body: some View {
    if let card = line.card {
      CardView(
        card: card, show: rolling
      )
      .accessibilityElement(
        children: .ignore
      )
      .accessibilityLabel(line.text)
      .accessibilityAddTraits(.isStaticText)
    } else {
      words
    }
  }

  /// What to call as a new card rolls in;
  /// `nil` if it isn't new.
  private var rolling: (() -> Void)? {
    guard cards.isFresh(line.id) else {
      return nil
    }
    return { cards.show(line.id) }
  }

  private var words: some View {
    let kind = line.kind
    let small = kind == .detail
    return Text(line.text)
      .font(small ? .footnote : .body)
      .italic(kind == .player)
      .foregroundStyle(
        kind == .narration
          ? .primary : .secondary
      )
      .frame(minHeight: height)
  }
}
