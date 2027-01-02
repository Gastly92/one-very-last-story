import SwiftUI

/// How the adventure's turns went: how
/// often the review read a turn's changes
/// differently and how that was settled,
/// what was asked and refused, and the
/// typical wait (`Mark`); then every
/// turn, newest first, each with a flag
/// for one the story got wrong anyway; and
/// a report of the story to share.
struct TurnsView: View {
  @Environment(Desk.self)
  private var desk

  let campaign: Campaign

  init(campaign: Campaign) {
    self.campaign = campaign
  }

  var body: some View {
    List {
      counts
      Section {
        ForEach(
          campaign.turnRows, content: turn
        )
      } header: {
        Text("Turns")
      } footer: {
        Text("""
          Flag a turn the story got wrong \
          anyway, such as a thing you used \
          and still have. The share button \
          makes a file for whoever fixes \
          the app: the whole story, what \
          you haven’t found out yet \
          included, and the tries that \
          stopped. Your sign-in isn’t in it.
          """)
      }
    }
    .navigationTitle("Turns")
    .toolbar { sharing }
    .showsWriting(campaign)
  }

  /// How the turns went, counted.
  private var counts: some View {
    Section {
      ForEach(campaign.tally) {
        LabeledContent(
          $0.label, value: $0.value
        )
      }
    } footer: {
      Text("""
        The Keeper checks each turn’s \
        changes against its story, and \
        the Guardian says what you have \
        against harm. The Joker stirs \
        things up now and then.
        """)
    }
  }

  /// Shares the story's report, for whoever
  /// fixes the app.
  @ViewBuilder
  private var sharing: some View {
    if let save = campaign.save {
      let report = StoryReport(
        title: campaign.title,
        save: save,
        turn: desk.turn(of: campaign).facts
      )
      ShareLink(
        item: report,
        preview: SharePreview(report.name)
      ) {
        Label(
          "Share a report",
          systemImage: "square.and.arrow.up"
        )
      }
    }
  }

  /// A turn: what the player did, how its
  /// review went, and its flag.
  private func turn(
    _ row: TurnRow
  ) -> some View {
    HStack {
      VStack(alignment: .leading) {
        Text(row.title)
        Text(
          row.notes.joined(separator: "\n")
        )
        .font(.footnote)
        .foregroundStyle(.secondary)
      }
      .fullWidth(.leading)
      Button {
        campaign.flag(row.id)
      } label: {
        Label(
          row.flagTitle,
          systemImage: row.flagSymbol
        )
        .labelStyle(.iconOnly)
      }
      .buttonStyle(.borderless)
      .disabled(!row.canFlag)
    }
  }
}
