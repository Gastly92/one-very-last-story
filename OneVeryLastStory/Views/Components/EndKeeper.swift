import SwiftUI

/// Keeps the story's end in view as the
/// keyboard opens, if it was before: the
/// keyboard covered the suggestions, as the
/// list stays where its top is.
struct EndKeeper: ViewModifier {
  /// Whether the story's end is in view.
  private let isAtEnd: Bool
  private let jump: StoryJumps.Jump
  /// Whether it was as the keyboard began
  /// to open.
  @State private var wasAtEnd: Bool

  init(
    isAtEnd: Bool,
    jump: @escaping StoryJumps.Jump
  ) {
    self.isAtEnd = isAtEnd
    self.jump = jump
    _wasAtEnd = State(initialValue: false)
  }

  func body(content: Content) -> some View {
    content
      .onReceive(
        NotificationCenter.default.publisher(
          for: UIResponder
            .keyboardWillShowNotification
        )
      ) { _ in
        wasAtEnd = wasAtEnd || isAtEnd
      }
      .onReceive(
        NotificationCenter.default.publisher(
          for: UIResponder
            .keyboardDidShowNotification
        )
      ) { _ in
        if wasAtEnd {
          withAnimation { jump(.end) }
        }
        wasAtEnd = false
      }
  }
}
