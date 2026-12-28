import SwiftUI

/// Two buttons over the turn box: up to
/// what the player wrote before (each tap
/// one turn further back, then the very
/// top), and down to the very bottom:
/// under the last suggestion, or the
/// story's latest line if none show.
/// The first and last rows are asked for
/// at the far edge of the screen, which
/// the list can't reach, so it stops at
/// its own end: placed at the near edge,
/// the last row stopped short of the
/// space under it, and down from the
/// very bottom scrolled back up.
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
        let line = lines.above(cursor)
        cursor = line
        jump(
          .line(line),
          line == 0 ? .bottom : .top
        )
      }
      Button(
        "Latest",
        systemImage: "chevron.down"
      ) {
        cursor = nil
        jump(lines.bottom(end), .top)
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
