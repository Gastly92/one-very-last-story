import Foundation

/// Paints a picture of where the story
/// is: PNG or JPEG data.
protocol Painter: Sendable {
  func paint(
    _ save: Save
  ) async throws -> Data
}

/// The painter in UI and snapshot tests:
/// a small plain picture.
struct SamplePainter: Painter {
  /// A two-by-three blue PNG.
  static let picture = Data(
    base64Encoded: """
      iVBORw0KGgoAAAANSUhEUgAAAAIAAAADCAIA\
      AAA2iEnWAAAAEElEQVR42mPQi8kDIgYUCgA7\
      nQXRfq/POgAAAABJRU5ErkJggg==
      """
  ) ?? Data()

  func paint(_: Save) -> Data {
    Self.picture
  }
}

/// The Look around screen: nothing asked
/// yet, a picture being painted, the
/// picture, or why there's none (with
/// the error itself, to report).
enum Look: Equatable {
  case idle
  case painting
  case shown(Data)
  case failed(String, detail: String)

  /// The picture, once painted.
  var picture: Data? {
    if case .shown(let data) = self {
      return data
    }
    return nil
  }

  var isPainting: Bool { self == .painting }

  /// The button's title.
  var action: String {
    picture == nil
      ? String(localized: "Paint the scene")
      : String(localized: "Paint it again")
  }

  /// Under the button: what's happening,
  /// or what went wrong.
  var status: String? {
    switch self {
    case .painting:
      String(localized: """
        ChatGPT is painting the scene. \
        This can take a minute.
        """)
    case .failed(let message, _):
      message
    case .idle, .shown:
      nil
    }
  }

  /// The error itself, if it failed.
  var detail: String? {
    if case .failed(_, let detail) = self {
      return detail
    }
    return nil
  }

  /// Has `painter` paint `save`'s scene:
  /// the picture, or why there's none.
  static func paint(
    _ save: Save,
    with painter: any Painter
  ) async -> Self {
    do {
      return .shown(
        try await painter.paint(save)
      )
    } catch {
      return failure(error)
    }
  }

  /// The screen after `error`.
  static func failure(
    _ error: any Error
  ) -> Self {
    .failed(
      message(error),
      detail: String(describing: error)
    )
  }

  /// What the screen says about `error`.
  private static func message(
    _ error: any Error
  ) -> String {
    switch PitchProblem(error) {
    case .signedOut:
      String(localized: """
        Your ChatGPT sign-in ended. Sign in \
        again under Settings, then try \
        again.
        """)
    case .usageLimit:
      String(localized: """
        Your ChatGPT plan has no usage left \
        for this app for now. Check Usage \
        in ChatGPT’s settings, or try \
        again later.
        """)
    case .failed:
      String(localized: """
        ChatGPT couldn’t paint the scene. \
        Your plan may not allow pictures \
        in this app. You can try again.
        """)
    }
  }
}
