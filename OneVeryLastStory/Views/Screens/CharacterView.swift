import SwiftUI

/// The character sheet: their layers (what
/// keeps them in the fight), how much
/// they carry against what they can,
/// everything they have in one list (each
/// thing's place under its name, if the
/// story gave it one), and what each
/// companion carries.
struct CharacterView: View {
  let save: Save

  var body: some View {
    List {
      layers
      Section("Inventory") {
        if let load = save.loadLabel {
          LabeledContent("Load", value: load)
        }
        ForEach(save.items) {
          ItemRow(stack: $0)
        }
      }
      ForEach(save.party) { companion in
        Section(companion.name) {
          carried(companion.items)
        }
      }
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

  /// What a companion carries.
  @ViewBuilder
  private func carried(
    _ items: [Stack]
  ) -> some View {
    if items.isEmpty {
      Text("Carries nothing.")
        .foregroundStyle(.secondary)
    } else {
      ForEach(items) {
        ItemRow(stack: $0)
      }
    }
  }
}
