import SwiftUI

private struct ChatGPTKey: EnvironmentKey {
  static let defaultValue:
    any ChatGPTAccess = NoAccess()
}

extension EnvironmentValues {
  /// The ChatGPT account the live narrator
  /// plays on (none unless set).
  var chatGPT: any ChatGPTAccess {
    get { self[ChatGPTKey.self] }
    set { self[ChatGPTKey.self] = newValue }
  }
}
