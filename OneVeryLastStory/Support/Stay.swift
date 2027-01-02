import UIKit

/// Time to finish something after the app
/// leaves the screen: iOS gives about half
/// a minute, then asks for it back.
@MainActor
final class Stay {
  private var id =
    UIBackgroundTaskIdentifier.invalid

  /// Asks for the time, and gives what to
  /// call once it isn't needed.
  static func begin()
    -> @MainActor () -> Void {
    let stay = Stay()
    stay.id = UIApplication.shared
      .beginBackgroundTask(
        expirationHandler: stay.end
      )
    return stay.end
  }

  /// Gives the time back, once.
  private func end() {
    let old = id
    id = .invalid
    if old != .invalid {
      UIApplication.shared
        .endBackgroundTask(old)
    }
  }
}

extension Presence {
  /// Follows the app as it leaves the screen
  /// and comes back, by what `center`
  /// posts.
  func follow(
    _ center: NotificationCenter = .default
  ) {
    center.addObserver(
      self,
      selector: #selector(left),
      name: UIApplication
        .didEnterBackgroundNotification,
      object: nil
    )
    center.addObserver(
      self,
      selector: #selector(returned),
      name: UIApplication
        .willEnterForegroundNotification,
      object: nil
    )
  }

  @objc
  private func left() {
    leave()
  }

  @objc
  private func returned() {
    arrive()
  }
}

extension Desk {
  /// The desk for a launch on `screen`:
  /// each turn as the screen shows it.
  convenience init(
    for screen: ScreenID,
    defaults: UserDefaults
  ) {
    let presence = Presence()
    presence.follow()
    self.init(
      Ways(
        presence: presence,
        hold: Stay.begin,
        online: Reach.online,
        drafts: Drafts(defaults: defaults)
      ),
      pose: Pose(
        isBusy: screen.isPlaying,
        problem: screen.problem
      )
    )
  }
}
