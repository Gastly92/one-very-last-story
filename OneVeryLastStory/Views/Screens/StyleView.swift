import SwiftUI

/// How the adventure's story is told
/// (`StylePickers`), which the player can
/// change between turns, and what it was
/// written from (`Pitch`), if that was kept.
struct StyleView: View {
  let save: Save
  /// Restyles the adventure.
  private let restyle: (Style) -> Void

  init(
    save: Save,
    restyle: @escaping (Style) -> Void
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
      if let pitch = save.pitch {
        Section(pitch.title) {
          ForEach(pitch.lines, id: \.self) {
            Text($0)
          }
        }
      }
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
      restyle(next)
    }
  }
}
