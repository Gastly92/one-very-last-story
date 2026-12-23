import SwiftUI

/// A save this version can't read: kept
/// as it is, with nothing to tap.
struct Unreadable: View {
  var body: some View {
    List {
      Label(
        "Can’t open this adventure",
        systemImage:
          "exclamationmark.triangle"
      )
      .foregroundStyle(.red)
      Text("""
        It may be from a newer version of \
        the app, or damaged. It’s kept as \
        it was, so update the app and try \
        again.
        """)
    }
  }
}
