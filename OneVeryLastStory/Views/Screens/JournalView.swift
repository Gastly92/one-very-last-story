import SwiftUI

/// The journal: the quests the character
/// took up, as far as they know; the people,
/// animals and important things they met, by
/// kind, newest first, each with the
/// narrator's note on it and what they
/// are to the character; then every d20
/// rolled in the adventure, newest first,
/// and the way to how its turns went
/// (`TurnsView`).
struct JournalView: View {
  let save: Save
  let campaign: Campaign

  init(save: Save, in campaign: Campaign) {
    self.save = save
    self.campaign = campaign
  }

  var body: some View {
    List {
      Section {
        Text("""
          The quests you take up, the \
          people, animals and important \
          things you meet, and every roll \
          of the dice, are noted here as \
          the story goes.
          """)
          .foregroundStyle(.secondary)
      }
      quests
      ForEach(save.journal.groups) { group in
        Section(group.kind.title) {
          ForEach(
            group.figures, content: row
          )
        }
      }
      rolls
      Section {
        NavigationLink {
          TurnsView(campaign: campaign)
        } label: {
          Text("How turns went")
        }
      }
    }
    .navigationTitle("Journal")
  }

  /// The quests, by how they stand.
  private var quests: some View {
    ForEach(save.quests) { group in
      Section(group.title) {
        ForEach(
          group.quests, content: quest
        )
      }
    }
  }

  private var rolls: some View {
    Section {
      ForEach(save.rolls, content: roll)
    } header: {
      Text("Rolls")
    } footer: {
      Text(save.rollSummary)
    }
  }

  /// A roll: what it was for, and how it
  /// came out.
  private func roll(
    _ roll: RollRow
  ) -> some View {
    VStack(alignment: .leading) {
      Text(roll.title)
      Text(roll.detail)
        .font(.footnote)
        .foregroundStyle(.secondary)
    }
    .accessibilityElement(children: .combine)
  }

  /// A quest: who asked, what's known of it
  /// and the time there is, if any is known.
  private func quest(
    _ quest: QuestRow
  ) -> some View {
    VStack(alignment: .leading) {
      Text(quest.name)
      Group {
        if let giver = quest.giver {
          Text("Asked by \(giver)")
        }
        ForEach(quest.notes, id: \.self) {
          Text($0)
        }
        if let time = quest.time {
          Text(time)
        }
      }
      .font(.footnote)
      .foregroundStyle(.secondary)
    }
    .accessibilityElement(children: .combine)
  }

  /// An entry: its name, what it is to
  /// the character and its note, if it
  /// has them.
  private func row(
    _ figure: Figure
  ) -> some View {
    VStack(alignment: .leading) {
      HStack {
        Text(figure.name)
        if let bond = figure.bond {
          Spacer()
          Text(bond)
            .foregroundStyle(.secondary)
        }
      }
      if !figure.note.isEmpty {
        Text(figure.note)
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
  }
}
