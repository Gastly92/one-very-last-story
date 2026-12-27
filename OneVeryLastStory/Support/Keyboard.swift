import UIKit

/// The keyboard, from anywhere in the app.
@MainActor
enum Keyboard {
  /// Puts it away at once: whatever field
  /// is being typed in gives it up before
  /// this returns. A field still typed in
  /// when another screen opens gets the
  /// keyboard back on the way back.
  static func dismiss() {
    let resign = #selector(
      UIResponder.resignFirstResponder
    )
    UIApplication.shared.sendAction(
      resign, to: nil, from: nil, for: nil
    )
  }
}
