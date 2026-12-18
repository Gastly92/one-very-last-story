import Foundation

extension ChatGPT {
  /// The models the account lists, in
  /// ChatGPT's order (never none).
  static func models(
    token: String,
    transport: any Transport
  ) async throws -> [ListedModel] {
    var body = ""
    let status = try await transport.send(
      try request("models", token: token)
    ) { _, line in
      body += line + "\n"
    }
    guard ChatGPTModel.isOK(status) else {
      throw ChatGPTError(
        status: status, body: body
      )
    }
    let list = try JSONDecoder().decode(
      ModelList.self, from: Data(body.utf8)
    )
    let listed = list.models.filter {
      $0.visibility == "list"
    }
    guard !listed.isEmpty else {
      throw ChatGPTError.noModel
    }
    return listed
  }
}

extension [ListedModel] {
  /// The slug of the model `slug` names if
  /// it's listed, else of the first one
  /// (empty if none is).
  func pick(_ slug: String?) -> String {
    let named = first { $0.slug == slug }
    return (named ?? first)?.slug ?? ""
  }
}

/// The account's models.
struct ModelList: Decodable {
  let models: [ListedModel]
}

/// A model: `slug` goes in requests,
/// `displayName` is what people see.
struct ListedModel: Decodable, Equatable,
  Sendable {
  let slug: String
  let displayName: String
  let visibility: String

  private enum CodingKeys: String,
    CodingKey {
    case slug
    case displayName = "display_name"
    case visibility
  }
}
