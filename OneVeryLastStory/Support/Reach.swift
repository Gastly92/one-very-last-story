import Network

/// Whether the phone is online.
enum Reach {
  /// Returns once it is, or when cancelled.
  static func online() async {
    _ = await NWPathMonitor().first {
      $0.status == .satisfied
    }
  }
}
