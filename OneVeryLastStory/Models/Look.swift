import UIKit

/// Paints a picture of where the story
/// is: PNG or JPEG data.
protocol Painter: Sendable {
  func paint(
    _ save: Save
  ) async throws -> Data
}

extension Data {
  /// Whether it's a picture the phone
  /// can draw.
  var isPicture: Bool {
    UIImage(data: self) != nil
  }
}

/// The painter in UI and snapshot tests:
/// a small plain picture. One that
/// `stalls` never finishes, for tests of
/// leaving mid-picture.
struct SamplePainter: Painter {
  var stalls = false

  /// A two-by-three blue PNG.
  static let picture = Data([
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A,
    0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00,
    0x00, 0x02, 0x00, 0x00, 0x00, 0x03,
    0x08, 0x02, 0x00, 0x00, 0x00, 0x36,
    0x88, 0x49, 0xD6, 0x00, 0x00, 0x00,
    0x10, 0x49, 0x44, 0x41, 0x54, 0x78,
    0xDA, 0x63, 0xD0, 0x8B, 0xC9, 0x03,
    0x22, 0x06, 0x14, 0x0A, 0x00, 0x3B,
    0x9D, 0x05, 0xD1, 0x7E, 0xAF, 0xCF,
    0x3A, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60,
    0x82
  ])

  func paint(
    _: Save
  ) async throws -> Data {
    if stalls {
      try await Task.sleep(
        for: .seconds(3600)
      )
    }
    return Self.picture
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
