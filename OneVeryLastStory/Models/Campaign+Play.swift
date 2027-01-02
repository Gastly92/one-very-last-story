import Foundation
import SwiftData

/// Keeps changes for good: the model
/// context, or a fake in tests.
@MainActor
protocol Saving {
  func save() throws
}

extension ModelContext: Saving {}

extension Campaign {
  /// The sample adventure, started at
  /// `date`.
  static func sample(
    at date: Date
  ) -> Campaign {
    let campaign = Campaign(
      title: Sample.title,
      created: date
    )
    campaign.keep(.start())
    return campaign
  }

  /// The campaign's state, or `nil` if it
  /// can't be read (damaged, from a newer
  /// version, or deleted as its turn was
  /// played). An unreadable save is never
  /// written over.
  var save: Save? {
    isGone ? nil : try? JSONDecoder()
      .decode(Save.self, from: data)
  }

  /// Has the story told in `style` from
  /// the next turn. Not while a turn is
  /// being played: it began on the save
  /// as it was.
  func restyle(_ style: Style) {
    guard var next = save,
      next.pending == nil
    else { return }
    next.style = style
    keep(next)
  }

  /// Flags the turn `id` as one the story
  /// got wrong, or takes its flag off. Not
  /// while a turn is being played: it
  /// began on the save as it was.
  func flag(_ id: String) {
    guard var next = save,
      next.pending == nil
    else { return }
    if next.flagged.contains(id) {
      next.flagged.removeAll { $0 == id }
    } else {
      next.flagged.append(id)
    }
    keep(next)
  }

  /// The Turns screen's counts and turns;
  /// none if the save can't be read.
  var tally: [Fact] { save?.tally ?? [] }
  var turnRows: [TurnRow] {
    save?.turnRows ?? []
  }

  /// Replaces the state with `save`.
  func keep(_ save: Save) {
    let json = try? JSONEncoder()
      .encode(save)
    data = json ?? data
  }
}
