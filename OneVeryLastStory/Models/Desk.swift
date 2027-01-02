import Foundation
import Observation

/// Every story's turns (`LiveTurn`), one
/// each, for as long as the app is open, so
/// more than one story can be played at once
/// (since 0.18.1).
@MainActor
@Observable
final class Desk {
  /// What its turns are played with.
  struct Ways {
    let presence: Presence
    /// Asks for time in the background.
    var hold: Lease?
    /// Returns once the phone is online, or
    /// it's cancelled.
    var online: Online?
    var drafts: Drafts
    var patience = Patience()
  }

  /// How each turn stands at first: played,
  /// or stopped (for screenshots).
  struct Pose {
    var isBusy = false
    var problem: TurnProblem?
  }

  let ways: Ways
  private let pose: Pose
  @ObservationIgnored private var plays:
    [ObjectIdentifier: LiveTurn] = [:]

  init(_ ways: Ways, pose: Pose = Pose()) {
    self.ways = ways
    self.pose = pose
  }

  /// `campaign`'s turn: always the same one.
  func turn(
    of campaign: Campaign
  ) -> LiveTurn {
    let key = ObjectIdentifier(campaign)
    if let play = plays[key] {
      return play
    }
    let play = LiveTurn(
      campaign,
      with: ways,
      isBusy: pose.isBusy,
      problem: pose.problem
    )
    plays[key] = play
    return play
  }

  /// Forgets `campaign`, about to be
  /// deleted, and what was typed in it.
  func close(_ campaign: Campaign) {
    ways.drafts.keep("", for: campaign)
    plays[ObjectIdentifier(campaign)] = nil
  }
}

/// Whether the app is on the screen: a turn
/// that lost its connection waits for that.
@MainActor
final class Presence {
  private var isAway = false
  private var waiting:
    [CheckedContinuation<Void, Never>] = []

  /// The app left the screen.
  func leave() {
    isAway = true
  }

  /// The app is on the screen again.
  func arrive() {
    isAway = false
    for one in waiting {
      one.resume()
    }
    waiting = []
  }

  /// Returns once the app is on the screen.
  func back() async {
    guard isAway else {
      return
    }
    await withCheckedContinuation {
      waiting.append($0)
    }
  }
}

/// What the player typed in each story and
/// hasn't sent, kept as it's typed.
@MainActor
struct Drafts {
  static let key = "turnDrafts"

  let defaults: UserDefaults

  private var all: [String: String] {
    defaults.dictionary(forKey: Self.key)
      as? [String: String] ?? [:]
  }

  func draft(
    for campaign: Campaign
  ) -> String {
    all[Self.id(campaign)] ?? ""
  }

  /// Keeps `text`; nothing, if it's empty.
  func keep(
    _ text: String,
    for campaign: Campaign
  ) {
    var next = all
    next[Self.id(campaign)] =
      text.isEmpty ? nil : text
    defaults.set(next, forKey: Self.key)
  }

  /// When a story began is its own.
  private static func id(
    _ campaign: Campaign
  ) -> String {
    let began = campaign.created
    return "\(began.timeIntervalSince1970)"
  }
}
