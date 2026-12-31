import SwiftUI

/// One line of the story: what happened,
/// what the player did, or a roll or change
/// in small print.
struct StoryLine: View {
  let line: Line
  /// The row's least height.
  let height: CGFloat

  var body: some View {
    let kind = line.kind
    let small = kind == .detail
    Text(line.text)
      .font(small ? .footnote : .body)
      .italic(kind == .player)
      .foregroundStyle(
        kind == .narration
          ? .primary : .secondary
      )
      .frame(minHeight: height)
  }
}
