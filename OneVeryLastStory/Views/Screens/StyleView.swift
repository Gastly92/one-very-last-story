import SwiftUI

/// How the adventure's story is told
/// (`StylePickers`), which the player can
/// change between turns.
struct StyleView: View {
  let save: Save
  /// Restyles the adventure; `nil` where
  /// there's none to change (snapshots).
  private let restyle: ((Style) -> Void)?

  init(
    save: Save,
    restyle: ((Style) -> Void)? = nil
  ) {
    self.save = save
    self.restyle = restyle
  }

  var body: some View {
    List {
      StylePickers(
        tone: bound(\.tone),
        will: bound(\.will),
        length: bound(\.length),
        note: """
          Changes count from your next \
          turn.
          """
      )
      .disabled(save.pending != nil)
    }
    .navigationTitle("How it’s told")
  }

  /// One of the style's choices; setting
  /// it restyles the adventure.
  private func bound<Choice>(
    _ path: WritableKeyPath<Style, Choice>
  ) -> Binding<Choice> {
    let style = save.style ?? Style()
    return Binding {
      style[keyPath: path]
    } set: {
      var next = style
      next[keyPath: path] = $0
      restyle?(next)
    }
  }
}
