import SwiftUI

/// Two buttons over the turn box: up to
/// what the player wrote before (each tap
/// one turn further back), and down to
/// the very bottom: the last suggestion,
/// or the story's latest line if none
/// show.
struct StoryJumps: View {
  typealias Jump = (Spot, UnitPoint) -> Void

  private let lines: [Line]
  /// The last suggestion shown under the
  /// story, if any are.
  private let end: String?
  /// Scrolls the story to a row, placed
  /// at the anchor.
  private let jump: Jump
  /// The player's line last jumped to.
  @State private var cursor: Int?

  init(
    lines: [Line],
    end: String?,
    jump: @escaping Jump
  ) {
    self.lines = lines
    self.end = end
    self.jump = jump
    _cursor = State(initialValue: nil)
  }

  var body: some View {
    HStack(spacing: 12) {
      Button(
        "Previous message",
        systemImage: "chevron.up"
      ) {
        let turn = lines.turn(before: cursor)
        cursor = turn
        jump(.line(turn ?? 0), .top)
      }
      .disabled(
        lines.turn(before: cursor) == nil
      )
      Button(
        "Latest",
        systemImage: "chevron.down"
      ) {
        cursor = nil
        jump(lines.bottom(end), .bottom)
      }
    }
    .labelStyle(.iconOnly)
    .buttonStyle(.bordered)
    .buttonBorderShape(.circle)
    .controlSize(.large)
    .padding(.horizontal)
    .padding(.bottom, 8)
    .fullWidth(.trailing)
    // A new turn starts the way up from
    // its own message again.
    .onChange(of: lines.turn(before: nil)) {
      cursor = nil
    }
  }
}

extension ScrollViewProxy {
  /// Scrolls to a row by its own id (see
  /// `Spot`).
  func show(
    _ spot: Spot, at anchor: UnitPoint
  ) {
    switch spot {
    case let .line(id):
      scrollTo(id, anchor: anchor)
    case let .idea(text):
      scrollTo(text, anchor: anchor)
    }
  }
}
