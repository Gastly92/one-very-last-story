import SwiftUI

/// The journal: the people, animals and
/// important things the character met, by
/// kind, newest first, each with the
/// narrator's note on it.
struct JournalView: View {
  let save: Save

  init(save: Save) {
    self.save = save
  }

  var body: some View {
    List {
      Section {
        Text("""
          The people, animals and important \
          things you meet are noted here \
          as the story goes.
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
    }
    .navigationTitle("Journal")
  }

  /// An entry: its name, and its note if
  /// it has one.
  private func row(
    _ figure: Figure
  ) -> some View {
    VStack(alignment: .leading) {
      Text(figure.name)
      if !figure.note.isEmpty {
        Text(figure.note)
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
  }
}
