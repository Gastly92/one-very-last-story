import Network

/// Whether the phone is online.
enum Reach {
  /// Returns once it is, or when cancelled.
  static func online() async {
    for await path in NWPathMonitor()
      where path.status == .satisfied {
      return
    }
  }
}
