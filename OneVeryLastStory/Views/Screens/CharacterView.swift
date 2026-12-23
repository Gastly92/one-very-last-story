import SwiftUI

/// The character sheet: their layers (what
/// keeps them in the fight), how much
/// they carry against what they can,
/// everything they have in one list (each
/// thing's place under its name, if the
/// story gave it one), what each companion
/// carries, and how the story is told,
/// which the player can change between
/// turns.
struct CharacterView: View {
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
      layers
      Section("Inventory") {
        if let load = save.loadLabel {
          LabeledContent("Load", value: load)
        }
        ForEach(save.items, content: row)
      }
      ForEach(save.party) { companion in
        Section(companion.name) {
          carried(companion.items)
        }
      }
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
    .navigationTitle("Character")
  }

  private var layers: some View {
    Section {
      ForEach(save.layers) {
        LabeledContent(
          $0.name, value: $0.label
        )
      }
    } header: {
      Text("Layers")
    } footer: {
      Text("""
        Harm comes off the top layer \
        first. With nothing left in any, \
        you’re out of the fight.
        """)
    }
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

  /// What a companion carries.
  @ViewBuilder
  private func carried(
    _ items: [Stack]
  ) -> some View {
    if items.isEmpty {
      Text("Carries nothing.")
        .foregroundStyle(.secondary)
    } else {
      ForEach(items, content: row)
    }
  }

  /// An item: its name, where it is if
  /// it's out of the pack, what's known
  /// about it (its note, what it weighs
  /// and lets them carry), and how many.
  private func row(
    _ stack: Stack
  ) -> some View {
    LabeledContent {
      Text(stack.count, format: .number)
    } label: {
      Text(stack.name)
      if let place = stack.place {
        Text(place)
      }
      if let note = stack.note {
        Text(note)
      }
      if let heft = stack.heft {
        fact(heft, "scalemass")
      }
      if let bonus = stack.bonus {
        fact(bonus, "bag")
      }
    }
  }

  /// A line about an item, after its icon.
  private func fact(
    _ text: String,
    _ symbol: String
  ) -> some View {
    HStack(spacing: 4) {
      Image(systemName: symbol)
        .accessibilityHidden(true)
      Text(text)
    }
    .font(.footnote)
    .foregroundStyle(.secondary)
  }
}
