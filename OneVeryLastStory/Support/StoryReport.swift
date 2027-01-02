import CoreTransferable
import Foundation

/// A story as a file to share with whoever
/// fixes the app (since 0.18.0): everything
/// saved of it, what the player isn't shown
/// included, and the tries that stopped. The
/// sign-in isn't in it: it's kept elsewhere.
struct StoryReport: Equatable, Sendable {
  /// What's in the file.
  private struct Content: Encodable {
    let app: String
    let system: String
    let title: String
    let save: Save
  }

  /// The longest file name, in characters.
  static let nameLength = 60

  let title: String
  let save: Save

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
    let encoder = JSONEncoder()
    encoder.outputFormatting = [
      .prettyPrinted, .sortedKeys,
      .withoutEscapingSlashes,
    ]
    let data = try encoder.encode(
      Content(
        app: version,
        system: ProcessInfo.processInfo
          .operatingSystemVersionString,
        title: title,
        save: save
      )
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
