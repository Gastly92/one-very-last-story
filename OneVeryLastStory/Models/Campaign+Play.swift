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
  /// can't be read (damaged, or from a
  /// newer version). An unreadable save is
  /// never written over.
  var save: Save? {
    try? JSONDecoder().decode(
      Save.self, from: data
    )
  }

  /// Replaces the state with `save`.
  func keep(_ save: Save) {
    let json = try? JSONEncoder()
      .encode(save)
    data = json ?? data
  }
}
