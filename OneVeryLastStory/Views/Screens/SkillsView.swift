import SwiftUI

/// What the character can do: the pools
/// their abilities draw on, with how much
/// is left of each, then their abilities,
/// skills and passives, each with the
/// narrator's note and what a use takes.
struct SkillsView: View {
  let save: Save

  init(save: Save) {
    self.save = save
  }

  var body: some View {
    List {
      Section {
        Text("""
          What your character can do is \
          noted here as the story goes. \
          Some abilities draw on a pool, \
          which refills with rest and \
          grows as the story earns it.
          """)
          .foregroundStyle(.secondary)
      }
      if !save.pools.isEmpty {
        Section("Pools") {
          ForEach(save.pools) { pool in
            LabeledContent(
              pool.name, value: pool.label
            )
          }
        }
      }
      ForEach(save.traits.groups) { group in
        Section(group.kind.title) {
          ForEach(
            group.traits, content: row
          )
        }
      }
    }
    .navigationTitle("Skills")
  }

  /// A skill: its name, what a use takes
  /// if it draws on a pool, and its note
  /// if it has one.
  private func row(
    _ trait: Trait
  ) -> some View {
    VStack(alignment: .leading) {
      HStack {
        Text(trait.name)
        Spacer()
        if let price = trait.price {
          Text(price)
            .foregroundStyle(.secondary)
        }
      }
      if !trait.note.isEmpty {
        Text(trait.note)
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
  }
}
