import SwiftUI

/// What the character can do: the pools
/// their abilities draw on, with how much
/// is left of each, then their abilities,
/// skills and passives, each with the
/// narrator's note, its number and what a
/// use takes; then each companion's
/// skills.
struct SkillsView: View {
  let save: Save

  init(save: Save) {
    self.save = save
  }

  var body: some View {
    List {
      intro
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
      companions
    }
    .navigationTitle("Skills")
  }

  private var intro: some View {
    Section {
      Text("""
        What your character can do is \
        noted here as the story goes. \
        Some abilities draw on a pool, \
        which refills with rest and \
        grows as the story earns it. A \
        number is added to the die when \
        a roll leans on that skill, and \
        it rises and falls with the \
        story.
        """)
        .foregroundStyle(.secondary)
    }
  }

  /// What each companion can do.
  private var companions: some View {
    ForEach(save.skilled) { companion in
      Section(companion.name) {
        ForEach(
          companion.traits, content: row
        )
      }
    }
  }

  /// A skill: its name, what a use takes
  /// if it draws on a pool, its number and
  /// its note, if it has them.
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
        if let strength = trait.strength {
          Text(strength)
            .monospacedDigit()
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
