import ScreenTests
import XCTest

/// A jump opens a screen afresh, within
/// the same launch, whatever was done on
/// the one before (`ScreenHost`,
/// `AppLaunch.reset`). Strict: a jump
/// that failed, with the app launched
/// again instead, fails here (`App.jump`).
final class JumpTests: XCTestCase {
  /// Signed out on one screen, a jump to
  /// the same screen is signed in again,
  /// and counts as one more jump.
  @MainActor
  func testJumpStartsAfresh() {
    let app = App.show(.settingsSignedIn)
    let signOut = app.button("Sign Out")
    XCTAssertTrue(signOut.appears())
    signOut.tap()
    XCTAssertTrue(signOut.disappears())
    let again = App.jump(
      to: .settingsSignedIn, in: app
    )
    XCTAssertTrue(
      again.button("Sign Out").appears()
    )
  }

  /// A launch isn't taken for a jump:
  /// with the app forgotten, `show`
  /// launches it again, as it does when
  /// a jump fails, and `App.jump` fails.
  @MainActor
  func testLaunchIsNoJump() {
    let app = App.show(.campaignsEmpty)
    ScreenJumping.forget()
    XCTExpectFailure("A launch, no jump") {
      let shown = App.jump(
        to: .settings, in: app
      )
      XCTAssertEqual(shown.jumps, 0)
    }
  }
}
