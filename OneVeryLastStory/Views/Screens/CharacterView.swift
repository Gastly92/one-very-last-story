import SwiftUI

/// The character sheet: their layers (what
/// keeps them in the fight), the way back
/// they look for, if any, the harm that
/// lasts and their needs, if any, how much
/// they carry against what they can,
/// everything they have in one list (each
/// thing's place under its name, if the
/// story gave it one), what they left in
/// places, and each companion's layers and
/// what they carry.
struct CharacterView: View {
  let save: Save

  var body: some View {
    List {
      layers
      if let search = save.search {
        seeking(search)
      }
      if !save.conditions.isEmpty {
        lasting
      }
      if !save.needs.isEmpty {
        needs
      }
      Section("Inventory") {
        if let room = save.room,
          let label = save.loadLabel {
          LoadRing(
            save: save,
            room: room,
            label: label
          )
        }
        ForEach(save.items) {
          ItemRow(stack: $0)
        }
      }
      ForEach(save.stores, content: left)
      ForEach(save.party) { companion in
        Section(companion.title) {
          shells(companion.layers)
          carried(companion.items)
        }
      }
    }
    .navigationTitle(save.title)
  }

  private var layers: some View {
    Section {
      shells(save.layers)
    } header: {
      Text("Layers")
    } footer: {
      Text("""
        Harm comes off the layer that \
        meets it, then the ones under it. \
        With nothing left in any, your \
        life hangs by a thread.
        """)
    }
  }

  /// The way back they look for.
  private func seeking(
    _ search: Search
  ) -> some View {
    Section(
      "A way back for \(search.name)"
    ) {
      WayDetails(
        way: search.way, time: search.time
      )
    }
  }

  /// The character's layers, or a
  /// companion's, each with what's left.
  private func shells(
    _ layers: [Layer]
  ) -> some View {
    ForEach(layers) {
      LabeledContent(
        $0.name, value: $0.label
      )
    }
  }

  /// Each lasting harm, and what would end
  /// it.
  private var lasting: some View {
    Section {
      ForEach(save.conditions) { harm in
        VStack(alignment: .leading) {
          Text(harm.name)
          if !harm.ends.isEmpty {
            Text("Ended by: \(harm.ends)")
              .font(.footnote)
              .foregroundStyle(.secondary)
          }
        }
      }
    } header: {
      Text("Lasting harm")
    } footer: {
      Text("""
        It wears at you as time passes, \
        until the story ends it.
        """)
    }
  }

  /// Each need, by the story's word for how
  /// it stands: never a number.
  private var needs: some View {
    Section {
      ForEach(save.needs) {
        LabeledContent(
          $0.name, value: $0.word
        )
      }
    } header: {
      Text("Needs")
    } footer: {
      Text("""
        They grow as the story’s time \
        passes. Left too long, they wear \
        at you.
        """)
    }
  }

  /// What the character left in a place.
  private func left(
    _ store: Store
  ) -> some View {
    Section("Left at \(store.place)") {
      ForEach(store.shelves) {
        ItemRow(stack: $0.row)
      }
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
