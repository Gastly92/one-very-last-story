import SwiftUI

/// The journal: the people, animals and
/// important things the character met, by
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
          The people, animals and important \
          things you meet, and every roll \
          of the dice, are noted here as \
          the story goes.
          """)
          .foregroundStyle(.secondary)
      }
      ForEach(save.journal.groups) { group in
        Section(group.kind.title) {
          ForEach(
            group.figures, content: row
          )
        }
      }
      Section {
        ForEach(save.rolls, content: roll)
      } header: {
        Text("Rolls")
      } footer: {
        Text(save.rollSummary)
      }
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
