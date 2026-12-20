import SwiftUI

/// The character sheet: health, how much
/// they carry against what they can, what
/// they have on them (held, worn,
/// balanced on their head: where the
/// story put it),
/// what's in their pack, coins too, and
/// what each companion carries.
struct CharacterView: View {
  let save: Save

  init(save: Save) {
    self.save = save
  }

  var body: some View {
    List {
      Section {
        LabeledContent(
          "Health", value: save.healthLabel
        )
        if let load = save.loadLabel {
          LabeledContent("Load", value: load)
        }
      }
      if !save.placed.isEmpty {
        Section("On you") {
          ForEach(save.placed, content: row)
        }
      }
      Section("Inventory") {
        ForEach(save.packed, content: row)
      }
      ForEach(save.party) { companion in
        Section(companion.name) {
          carried(companion.items)
        }
      }
    }
    .navigationTitle("Character")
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
        Text(heft)
      }
      if let bonus = stack.bonus {
        Text(bonus)
      }
    }
  }
}
