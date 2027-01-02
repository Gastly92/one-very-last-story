import SwiftUI

/// The character: their layers (what keeps
/// them in the fight) as bars, the way back
/// they look for, if any, the harm that
/// lasts and their needs, if any, the pools
/// their abilities draw on, what they can do
/// by kind, how much they carry against what
/// they can, everything they have in one
/// list (each thing's place under its name,
/// if the story gave it one), what they left
/// in places, and each companion's layers,
/// skills and things. What it all means is
/// on its own screen (`HelpView`).
struct CharacterView: View {
  let save: Save

  var body: some View {
    List {
      Section("Layers") {
        shells(save.layers)
      }
      if let search = save.search {
        seeking(search)
      }
      if !save.conditions.isEmpty {
        lasting
      }
      if !save.needs.isEmpty {
        needs
      }
      if !save.pools.isEmpty {
        pools
      }
      skills
      inventory
      ForEach(save.stores, content: left)
      ForEach(
        save.party, content: companion
      )
      help
    }
    .navigationTitle(save.title)
  }

  /// What it all means, for whoever asks.
  private var help: some View {
    Section {
      NavigationLink {
        HelpView()
      } label: {
        Label(
          "How this works",
          systemImage: "info.circle"
        )
      }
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
      MeterRow(meter: $0.meter)
    }
  }

  /// Each lasting harm, and what would end
  /// it.
  private var lasting: some View {
    Section("Lasting harm") {
      ForEach(save.conditions) { harm in
        VStack(alignment: .leading) {
          Text(harm.name)
          if !harm.ends.isEmpty {
            SmallPrint(
              text: Text(
                "Ended by: \(harm.ends)"
              )
            )
          }
        }
      }
    }
  }

  /// Each need, by the story's word for how
  /// it stands: never a number.
  private var needs: some View {
    Section("Needs") {
      ForEach(save.needs) {
        LabeledContent(
          $0.name, value: $0.word
        )
      }
    }
  }

  private var pools: some View {
    Section("Pools") {
      ForEach(save.pools, content: well)
    }
  }

  /// A pool: what's left of what it can
  /// hold now, how it comes back, and the
  /// need weighing on it, if they have one.
  private func well(
    _ pool: Pool
  ) -> some View {
    VStack(alignment: .leading) {
      MeterRow(
        meter: save.weighed(pool).meter
      )
      if let way = pool.refill {
        SmallPrint(
          text: Text(
            "Comes back: \(way.how)"
          )
        )
      }
      if let strain = save.strain(on: pool) {
        SmallPrint(text: Text(strain))
      }
    }
  }

  /// What the character can do, by kind.
  private var skills: some View {
    ForEach(save.traits.groups) { group in
      Section(group.kind.title) {
        ForEach(group.traits) {
          TraitRow(
            trait: $0,
            strain: save.strain(on: $0)
          )
        }
      }
    }
  }

  private var inventory: some View {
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

  /// A companion's layers, what they can do
  /// and what they carry.
  private func companion(
    _ one: Companion
  ) -> some View {
    Section(one.title) {
      shells(one.layers)
      ForEach(one.traits) {
        TraitRow(trait: $0, strain: nil)
      }
      if one.items.isEmpty {
        Text("Carries nothing.")
          .foregroundStyle(.secondary)
      }
      ForEach(one.items) {
        ItemRow(stack: $0)
      }
    }
  }
}
