@testable import OneVeryLastStory
import SwiftUI
import XCTest

/// The story's end stays in view as the
/// keyboard opens, if it was before.
@MainActor
final class EndKeeperTests: XCTestCase {
  /// Where it scrolled as the keyboard
  /// opened, with the story's end in view or
  /// not.
  private func scrolls(
    isAtEnd: Bool
  ) throws -> [Spot] {
    var spots: [Spot] = []
    let scene = try XCTUnwrap(
      UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .first
    )
    // Not the key window: pictures are
    // drawn in that.
    let window = UIWindow(windowScene: scene)
    let host = UIHostingController(
      rootView: Color.clear.modifier(
        EndKeeper(isAtEnd: isAtEnd) {
          spots.append($0)
        }
      )
    )
    window.rootViewController = host
    window.isHidden = false
    host.view.layoutIfNeeded()
    for name in [
      UIResponder
        .keyboardWillShowNotification,
      UIResponder
        .keyboardDidShowNotification,
      // Only what opens counts.
      UIResponder
        .keyboardDidShowNotification,
    ] {
      NotificationCenter.default.post(
        name: name, object: nil
      )
      RunLoop.main.run(
        until: .now.addingTimeInterval(0.2)
      )
    }
    window.isHidden = true
    return spots
  }

  func testScrolls() throws {
    XCTAssertEqual(
      try scrolls(isAtEnd: true), [.end]
    )
    XCTAssertEqual(
      try scrolls(isAtEnd: false), []
    )
  }
}
