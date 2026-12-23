import SwiftUI

/// Two buttons over the turn box: up to
/// what the player wrote before (each tap
/// one turn further back), and down to
/// the latest line of the story.
struct StoryJumps: View {
  private let lines: [Line]
  /// Scrolls the story to a line, placed
  /// at the anchor.
  private let jump: (Int, UnitPoint) -> Void
  /// The player's line last jumped to.
  @State private var cursor: Int?

  init(
    lines: [Line],
    jump: @escaping (Int, UnitPoint) -> Void
  ) {
    self.lines = lines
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
        jump(turn ?? 0, .top)
      }
      .disabled(
        lines.turn(before: cursor) == nil
      )
      Button(
        "Latest",
        systemImage: "chevron.down"
      ) {
        cursor = nil
        jump(lines.count - 1, .bottom)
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
