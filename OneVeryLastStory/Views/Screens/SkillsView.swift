import SwiftUI

/// What the character can do: the pools
/// their abilities draw on, with how much
/// is left of each and how it comes back,
/// then their abilities,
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
          ForEach(
            save.pools, content: well
          )
        }
      }
      ForEach(save.traits.groups) { group in
        Section(group.kind.title) {
          ForEach(group.traits) {
            row(
              $0, strain: save.strain(on: $0)
            )
          }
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
        which comes back in its own way \
        and grows as the story earns it. \
        A number is added to the die when \
        a roll leans on that skill, and \
        it rises and falls with the \
        story. A weakness can be worked \
        on: say how you practice, or \
        find someone to teach you.
        """)
        .foregroundStyle(.secondary)
    }
  }

  /// What each companion can do.
  private var companions: some View {
    ForEach(save.skilled) { companion in
      Section(companion.name) {
        ForEach(companion.traits) {
          row($0, strain: nil)
        }
      }
    }
  }

  /// A pool: what's left of what it can
  /// hold now, how it comes back, and the
  /// need weighing on it, if they have one.
  private func well(
    _ pool: Pool
  ) -> some View {
    VStack(alignment: .leading) {
      LabeledContent(
        pool.name,
        value: save.weighed(pool).label
      )
      if let way = pool.refill {
        note(Text("Comes back: \(way.how)"))
      }
      if let strain = save.strain(on: pool) {
        note(Text(strain))
      }
    }
  }

  /// Small print under a pool or a skill.
  private func note(
    _ text: Text
  ) -> some View {
    text
      .font(.footnote)
      .foregroundStyle(.secondary)
  }

  /// A skill: its name, what a use takes
  /// if it draws on a pool, its number, its
  /// note and the need weighing on it
  /// (`strain`), if it has them.
  private func row(
    _ trait: Trait,
    strain: String?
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
        note(Text(trait.note))
      }
      if let strain {
        note(Text(strain))
      }
    }
  }
}
