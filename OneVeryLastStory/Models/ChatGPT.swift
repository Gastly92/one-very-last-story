import Foundation

/// The ChatGPT plan-use route (see
/// docs/PLAN.md): the Responses API, paid
/// from the signed-in user's ChatGPT plan.
/// Requests must be streamed and not stored
/// (`store: false`), so each one carries
/// the turn so far.
enum ChatGPT {
  /// The API's base address.
  static let api = "https://api.openai.com/v1/"
  /// Where people see their plan's usage
  /// (shared with their other ChatGPT
  /// apps).
  static let usage =
    "https://chatgpt.com/settings/usage"

  /// The address in `text`.
  static func url(
    _ text: String
  ) throws -> URL {
    guard let url = URL(string: text) else {
      throw ChatGPTError.failed(text)
    }
    return url
  }

  /// A request to `path` with `token`, a
  /// POST if it has a JSON `body`.
  static func request(
    _ path: String,
    token: String,
    body: Data? = nil
  ) throws -> URLRequest {
    var request = URLRequest(
      url: try url(api + path)
    )
    request.setValue(
      "Bearer \(token)",
      forHTTPHeaderField: Header.auth
    )
    if let body {
      request.httpMethod = "POST"
      request.httpBody = body
      request.setValue(
        "application/json",
        forHTTPHeaderField: Header.type
      )
    }
    return request
  }

  /// The request for the narrator's next
  /// answer in `context`.
  static func answer(
    _ context: TurnContext,
    model: String,
    token: String
  ) throws -> URLRequest {
    let functions = try JSONSerialization
      .jsonObject(with: Data(tools.utf8))
    // Plan use takes function tools only in
    // a namespace (or as input items).
    let story: [String: Any] = [
      "type": "namespace",
      "name": namespace,
      "description": "the game's dice, "
        + "character and turn.",
      "tools": functions,
    ]
    let message = [
      "role": "user",
      "content": prompt(context),
    ]
    let body: [String: Any] = [
      "model": model,
      "instructions": instructions,
      "input": [message],
      "tools": [story],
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

  /// What the narrator is told about the
  /// game, every request.
  static let instructions = """
    You narrate a solo tabletop adventure. \
    The player writes what their character \
    does; tell what happens next, in the \
    second person and the player's \
    language, in a paragraph or two. Keep \
    to the story so far and the \
    character's sheet.

    Only the app rolls dice and changes the \
    character, through your tools. Before \
    telling the outcome of an action that \
    could fail, call `roll`. Call `change` \
    for anything the character gains, \
    spends, uses, loses or suffers. Coins \
    are items like any other: gold is \
    `gold`, and what a seller takes is up \
    to the story (most take gold; a witch \
    may want rare mushrooms).

    Everything the character has is in \
    their pack unless the sheet says where \
    it is. When the story moves something \
    (drawn, sheathed, held, worn, balanced \
    on their head, put away), `move` it \
    there. Infer what the player means: if \
    they use something the scene offers \
    that they don't have yet, like a bell \
    in an open chest, they take it first \
    (`add` it, then `move` it, in one \
    `change`).

    Call `finish` once the turn is told, \
    with up to four short things the \
    player could do next (none if the \
    story has ended). \
    The app keeps the story's memory from \
    what you give `finish`: older turns \
    come back to you only as their \
    `summary`, and the people, animals and \
    important things the character has \
    met only as the journal. So give a \
    `summary` of the turn in a sentence or \
    two (names, places, promises, what \
    changed), and in `met` everyone and \
    everything worth remembering that the \
    turn introduced or changed, each with \
    a short note on who or what it is and \
    how things stand now. Use the \
    journal's name to update an entry. \
    Call one tool at a time: its result \
    comes back in the turn so far, with \
    the words you already wrote. Never \
    make up a roll.
    """

  /// The game as the narrator sees it: the
  /// end of the story so far, the
  /// character with the turn's changes
  /// staged, and the turn so far.
  static func prompt(
    _ context: TurnContext
  ) -> String {
    let sheet = context.staged
    let pending = context.pending
    let rolls = pending.rolls.map(\.summary)
    let changes = pending.effects
      .map(\.receipt)
    let told = pending.told
      .joined(separator: "\n\n")
    return """
      The story so far:
      \(story(context.save))

      The character: health \
      \(sheet.health) of \
      \(sheet.maxHealth), items: \
      \(items(sheet.items)).

      The journal: \
      \(journal(context.save.journal))

      The player: \(context.message)

      The turn so far:
      Rolls: \(rolls.joined(separator: "; "))
      Changes: \
      \(changes.joined(separator: "; "))
      You wrote: \
      \(told)
      """
  }

  /// `stacks`, with how many of each and
  /// where it is if it's out of the pack.
  static func items(
    _ stacks: [Stack]
  ) -> String {
    stacks.map { stack in
      let count = stack.count
      let held = "\(stack.item) ×\(count)"
      guard let place = stack.place else {
        return held
      }
      return held + " (\(place))"
    }
    .joined(separator: ", ")
  }

  /// The namespace the tools are in; the
  /// model's calls come back with it.
  static let namespace = "story"

  /// The tools (`Tools`) as the Responses
  /// API takes them.
  static let tools = """
    [{"type": "function", "name": "roll",
    "description": "roll a d20 for an \
    action that could fail. Cost is what \
    the action takes whatever the roll.",
    "parameters": {"type": "object",
    "properties": {
    "action": {"type": "string",
    "description": "a short id, unique \
    this turn."},
    "label": {"type": "string",
    "description": "what's attempted, in \
    the player's language."},
    "target": {"type": "integer",
    "minimum": 2, "maximum": 20},
    "cost": {"type": "array",
    "items": \(change)}},
    "required": ["action", "label",
    "target"]}},
    {"type": "function", "name": "change",
    "description": "change the character \
    for an action.",
    "parameters": {"type": "object",
    "properties": {
    "action": {"type": "string"},
    "effects": {"type": "array",
    "items": \(change)}},
    "required": ["action", "effects"]}},
    {"type": "function", "name": "finish",
    "description": "end the turn.",
    "parameters": {"type": "object",
    "properties": {
    "suggestions": {"type": "array",
    "maxItems": 4,
    "items": {"type": "string"}},
    "summary": {"type": "string",
    "description": "the turn in a \
    sentence or two, for the story's \
    memory."},
    "met": {"type": "array",
    "description": "people, animals and \
    important things this turn introduced \
    or changed, for the journal.",
    "items": {"type": "object",
    "properties": {
    "name": {"type": "string"},
    "kind": {"type": "string", "enum": [
    "person", "animal", "thing"]},
    "note": {"type": "string",
    "description": "who or what it is \
    and how things stand now, in a \
    sentence."}},
    "required": ["name", "kind",
    "note"]}}},
    "required": ["suggestions",
    "summary"]}}]
    """

  /// Header names.
  private enum Header {
    static let auth = "Authorization"
    static let type = "Content-Type"
  }

  /// One change's schema (`ToolEffect`),
  /// for the narrator's and the reviewer's
  /// tools.
  static let change = """
    {"type": "object", "properties": {
    "kind": {"type": "string", "enum": [
    "add", "use", "hurt", "heal",
    "move"]},
    "amount": {"type": "integer",
    "minimum": 1, "description": "for \
    all but move."},
    "item": {"type": "string",
    "description": "for add, use and \
    move. Coins are items: gold is \
    gold."},
    "place": {"type": "string",
    "description": "only for move: where \
    the item is now, as the story says, \
    like in your hand or balanced on your \
    head. Leave out when it goes back in \
    the pack."}},
    "required": ["kind"]}
    """
}
