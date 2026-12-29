import XCTest

/// A jump opens a screen afresh, within
/// the same launch, whatever was done on
/// the one before (`ScreenHost`,
/// `AppLaunch.reset`). Strict: a jump
/// that fails, fails here (`app.jump`),
/// with no launch in its place.
final class JumpTests: XCTestCase {
  /// Signed out on one screen, a jump to
  /// the same screen is signed in again.
  @MainActor
  func testJumpStartsAfresh() {
    let app = App.show(.settingsSignedIn)
    let signOut = app.button("Sign Out")
    XCTAssertTrue(signOut.appears())
    signOut.tap()
    XCTAssertTrue(signOut.disappears())
    app.jump(to: .settingsSignedIn)
    XCTAssertTrue(signOut.appears())
  }
}
