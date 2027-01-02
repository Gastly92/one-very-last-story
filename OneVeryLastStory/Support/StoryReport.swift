import CoreTransferable
import Foundation

/// A story as a file to share with whoever
/// fixes the app (since 0.18.0): everything
/// saved of it, what the player isn't shown
/// included, and the tries that stopped. The
/// sign-in isn't in it: it's kept elsewhere.
struct StoryReport: Equatable, Sendable {
  /// The longest file name, in characters.
  static let nameLength = 60

  let title: String
  let save: Save
  /// How the turn being played stands, if
  /// one is (`LiveTurn.facts`).
  var turn: [String: String] = [:]

  /// The file's name: the story's title,
  /// with what a name can't hold left out.
  var name: String {
    let bad = CharacterSet(
      charactersIn: "/:\\"
    )
    .union(.newlines)
    .union(.controlCharacters)
    let safe = title
      .components(separatedBy: bad)
      .joined(separator: " ")
      .prefix(Self.nameLength)
    return "\(safe) report.txt"
  }

  /// The story, readable, in a file of its
  /// own in the temporary folder.
  func file() throws -> URL {
    let info = Bundle.main.infoDictionary
    let version = [
      "CFBundleShortVersionString",
      "CFBundleVersion",
    ]
    .compactMap { info?[$0] as? String }
    .joined(separator: " build ")
    let whole = try JSONSerialization
      .jsonObject(
        with: JSONEncoder().encode(save)
      )
    let data = try JSONSerialization.data(
      withJSONObject: [
        "app": version,
        "system": ProcessInfo.processInfo
          .operatingSystemVersionString,
        "title": title,
        "shared": Date().ISO8601Format(),
        "turn": turn,
        "save": whole,
      ] as [String: Any],
      options: [
        .prettyPrinted, .sortedKeys,
        .withoutEscapingSlashes,
      ]
    )
    let url = FileManager.default
      .temporaryDirectory
      .appending(path: name)
    try data.write(
      to: url,
      options: [
        .atomic, .completeFileProtection,
      ]
    )
    return url
  }
}

extension StoryReport: Transferable {
  static var transferRepresentation:
    some TransferRepresentation {
    FileRepresentation(
      exportedContentType: .plainText
    ) {
      SentTransferredFile(try $0.file())
    }
  }
}
