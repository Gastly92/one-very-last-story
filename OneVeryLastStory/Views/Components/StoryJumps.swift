import SwiftUI

/// Two buttons over the turn box: up to
/// what the player wrote before (each tap
/// one turn further back, then the
/// story's first line), and down to the
/// very bottom, under the suggestions
/// and the story's footer (`StoryEnd`).
struct StoryJumps: View {
  typealias Jump = (Spot) -> Void

  private let lines: [Line]
  /// Scrolls the story to a row.
  private let jump: Jump
  /// The player's line last jumped to.
  @State private var cursor: Int?

  init(
    lines: [Line],
    jump: @escaping Jump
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
        let line = lines.above(cursor)
        cursor = line
        jump(.line(line))
      }
      Button(
        "Latest",
        systemImage: "chevron.down"
      ) {
        cursor = nil
        jump(.end)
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

/// The story's last row, a point tall and
/// clear, in a section of its own under
/// the suggestions and the footer: where
/// the down button goes. A row of the
/// story can be taller than the screen
/// (a long paragraph, large text), so
/// its top or bottom edge is no place to
/// aim for the story's end.
struct StoryEnd: View {
  /// Whether the story is at its end: this
  /// row is on the screen.
  @Binding private var isShown: Bool

  init(isShown: Binding<Bool>) {
    _isShown = isShown
  }

  var body: some View {
    Section {
      ForEach(
        [Spot.end.row], id: \.self
      ) { _ in
        Color.clear
          .frame(height: 1)
          .listRowInsets(EdgeInsets())
          .listRowSeparator(.hidden)
          .listRowBackground(Color.clear)
          .accessibilityHidden(true)
          .onAppear { isShown = true }
          .onDisappear { isShown = false }
      }
    }
    .listSectionSpacing(0)
  }
}

extension View {
  /// On the story's list, so `StoryEnd`
  /// takes no room: the list asks no
  /// height of a row. Each other row
  /// then keeps the usual height by
  /// asking it of its own text, less
  /// the 15 points the row adds over and
  /// under it (`CampaignView.rowHeight`).
  func thinRows() -> some View {
    environment(
      \.defaultMinListRowHeight, 1
    )
  }
}

extension ScrollViewProxy {
  /// Scrolls a row's top to the top of the
  /// screen. The mark under the story
  /// can't get there, so the list stops
  /// at its very bottom.
  func show(_ spot: Spot) {
    scrollTo(spot.row, anchor: .top)
  }
}
