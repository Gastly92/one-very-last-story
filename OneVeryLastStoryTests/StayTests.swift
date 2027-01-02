@testable import OneVeryLastStory
import UIKit
import XCTest

/// Time in the background, and the app
/// leaving the screen and coming back.
@MainActor
final class StayTests: XCTestCase {
  /// The time is given back once; giving it
  /// back again does nothing.
  func testGivesBack() {
    let release = Stay.begin()
    release()
    release()
  }

  /// The Mac that runs the tests is online.
  func testOnline() async {
    await Reach.online()
  }

  func testFollows() async {
    let center = NotificationCenter()
    let presence = Presence()
    presence.follow(center)
    center.post(
      name: UIApplication
        .didEnterBackgroundNotification,
      object: nil
    )
    let back = expectation(
      description: "back"
    )
    back.isInverted = true
    let waiting = Task {
      await presence.back()
      back.fulfill()
    }
    await fulfillment(
      of: [back], timeout: 0.2
    )
    center.post(
      name: UIApplication
        .willEnterForegroundNotification,
      object: nil
    )
    await waiting.value
    await presence.back()
  }
}
