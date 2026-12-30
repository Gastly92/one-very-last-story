import SwiftData

extension Campaign {
  /// Whether it was deleted: its data must
  /// not be read or written any more. One
  /// that was never put in a store isn't.
  var isGone: Bool {
    let stored = persistentModelID
      .storeIdentifier != nil
    let loose = modelContext == nil
    return isDeleted || stored && loose
  }
}
