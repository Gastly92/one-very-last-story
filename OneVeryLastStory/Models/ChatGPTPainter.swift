import Foundation

/// The painter on the user's ChatGPT plan:
/// one streamed Responses request, with
/// the model picked in Settings (or the
/// first listed one), asks for a picture
/// of the scene through the hosted image
/// tool. Whether a plan allows that for
/// this app is the provider's to say: a
/// refusal comes back as the error.
struct ChatGPTPainter: Painter {
  let access: any ChatGPTAccess
  let transport: any Transport
  /// The picked model's slug, if any.
  let preferred: String?

  func paint(
    _ save: Save
  ) async throws -> Data {
    let token = try await access.token()
    let model = try await ChatGPT.models(
      token: token, transport: transport
    )
    .pick(preferred)
    let answer = try await ChatGPT.read(
      try ChatGPT.painting(
        save, model: model, token: token
      ),
      over: transport
    ) { _ in
      // Only its picture is wanted.
    }
    let picture = answer.picture.flatMap {
      Data(base64Encoded: $0)
    }
    guard let picture, picture.isPicture
    else {
      throw ChatGPTError.failed(
        ChatGPT.noPicture
      )
    }
    return picture
  }
}

extension ChatGPT {
  /// The error code when an answer came
  /// without a picture.
  static let noPicture = "no_picture"

  /// The request for a picture of
  /// `save`'s scene.
  static func painting(
    _ save: Save,
    model: String,
    token: String
  ) throws -> URLRequest {
    // Streaming needs at least one
    // partial image asked for.
    let tool: [String: Any] = [
      "type": "image_generation",
      "partial_images": 1,
    ]
    let message = [
      "role": "user",
      "content": scene(save),
    ]
    let body: [String: Any] = [
      "model": model,
      "instructions": painterRules,
      "input": [message],
      "tools": [tool],
      "tool_choice": [
        "type": "image_generation",
      ],
      "store": false,
      "stream": true,
    ]
    return try request(
      "responses",
      token: token,
      body: try JSONSerialization.data(
        withJSONObject: body
      )
    )
  }

  /// What the painter is told, every
  /// request.
  static let painterRules = """
    You illustrate a solo tabletop \
    adventure. Paint one picture of the \
    present moment as the character sees \
    it: the place, who and what is there, \
    the light and the mood, true to the \
    story's world. Upright, like a book \
    plate. No words, captions, borders or \
    interface in the picture. Generate \
    the image and write nothing else.
    """

  /// The scene as the painter sees it:
  /// the story so far and the journal.
  static func scene(
    _ save: Save
  ) -> String {
    """
    The story so far:
    \(story(save))

    Who and what the character has met: \
    \(journal(save.journal))

    Paint where the story is now.
    """
  }
}
