import Foundation

/// The writer on the user's ChatGPT plan:
/// one streamed Responses request turns the
/// player's idea into a new adventure's
/// opening, with the model picked in
/// Settings (or the first listed one). Its
/// one tool call, `begin`, gives the title,
/// the story's first words, the
/// character's layers, what they carry,
/// their skills and pools, and what the
/// player might do first. A
/// second request then checks the kit is
/// complete (`ChatGPTOutfit.swift`).
struct ChatGPTWriter: Writer {
  let access: any ChatGPTAccess
  let transport: any Transport
  /// The picked model's slug, if any.
  let preferred: String?
  /// How long the kit check may take
  /// before the adventure opens without
  /// it.
  var patience = Duration.seconds(20)
  /// How the adventure is to be told.
  var style: Style?
  /// Told each step as it's reached.
  var progress: Progress?

  func open(
    _ pitch: String
  ) async throws -> Opening {
    let token = try await access.token()
    let model = try await ChatGPT.models(
      token: token, transport: transport
    )
    .pick(preferred)
    await progress?(.writing)
    let call = try await ChatGPT.send(
      try ChatGPT.writing(
        pitch,
        model: model,
        token: token,
        style: style
      ),
      over: transport
    ) { _ in
      // Only its call is the opening.
    }
    guard let call else {
      throw ReviewError.noCall
    }
    let opening = try Self.opening(call)
    await progress?(.checking)
    return await outfitted(
      opening, model: model, token: token
    )
  }

  /// The opening `call` gives, or
  /// `ToolError` if it isn't `begin` or
  /// doesn't fit it.
  static func opening(
    _ call: ToolCall
  ) throws -> Opening {
    guard call.name == ChatGPT.begin else {
      throw ToolError.unknown(call.name)
    }
    guard let opening = try? JSONDecoder()
      .decode(
        Opening.self, from: call.arguments
      ),
      opening.isPlayable
    else {
      throw ToolError.invalid(call.name)
    }
    return opening
  }
}

extension Opening {
  /// Whether an adventure can start this
  /// way: a title, some story, one to
  /// `Layer.most` layers, each named once
  /// and holding 1 to `Layer.ceiling`,
  /// each item named once with a
  /// count from 1 to `Stack.most`, and one
  /// to four
  /// different suggestions, none blank
  /// (each is a button, known by its
  /// words).
  var isPlayable: Bool {
    let names = items.map(\.item)
    let shells = layers.map {
      $0.name.cut(to: Layer.nameLength)
        .lowercased()
    }
    let ideas = suggestions.map {
      $0.trimmingCharacters(
        in: .whitespacesAndNewlines
      )
    }
    return !title.isBlank
      && !intro.isEmpty
      && !intro.contains(where: \.isBlank)
      && (1...Layer.most)
        .contains(layers.count)
      && layers.allSatisfy {
        (1...Layer.ceiling).contains($0.size)
      }
      && !shells.contains(where: \.isEmpty)
      && Set(shells).count == shells.count
      && items.allSatisfy {
        $0.isCounted && !$0.item.isBlank
      }
      && Set(names).count == names.count
      && (1...4).contains(ideas.count)
      && !ideas.contains(where: \.isEmpty)
      && Set(ideas).count == ideas.count
  }
}

private extension String {
  var isBlank: Bool {
    trimmingCharacters(
      in: .whitespacesAndNewlines
    ).isEmpty
  }
}

extension ChatGPT {
  /// The writer's tool's name.
  static let begin = "begin"

  /// The request for an adventure's
  /// opening, written from `pitch` and
  /// told in `style`.
  static func writing(
    _ pitch: String,
    model: String,
    token: String,
    style: Style? = nil,
    spark: Spark = Spark()
  ) throws -> URLRequest {
    let tools = try JSONSerialization
      .jsonObject(
        with: Data(writerTools.utf8)
      )
    let writer: [String: Any] = [
      "type": "namespace",
      "name": namespace,
      "description": "the new adventure.",
      "tools": tools,
    ]
    let idea = pitch.isEmpty
      ? surprise(spark)
      : """
      The player's idea: \(pitch)
      """
    let message = [
      "role": "user",
      "content": """
        \(idea)

        \(manner(style))
        """,
    ]
    let body: [String: Any] = [
      "model": model,
      "instructions": opening,
      "input": [message],
      "tools": [writer],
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

  /// What the writer is asked when the
  /// player wants a surprise: an adventure
  /// from what the app drew, so each one
  /// differs.
  static func surprise(
    _ spark: Spark
  ) -> String {
    """
    The player gave no idea: surprise \
    them. So that no two surprises are \
    alike, the app drew these at random: \
    \(spark.kind), \(spark.place), about \
    \(spark.hero), with \(spark.trouble). \
    Invent the adventure from them. Take \
    them loosely: change one that won't \
    fit the rest, and make everything \
    else your own, far from your usual \
    choices.
    """
  }

  /// What the writer is told, every
  /// request.
  static let opening = """
    You open a new solo tabletop adventure \
    from the player's idea, in the \
    player's language. Give it a short \
    title. Write the story's first one to \
    three paragraphs of plain text (no \
    marks for bold or italics), in the \
    second person, ending where the player \
    can act.

    The adventure can be anywhere and \
    any time: past, present or future, \
    real or invented, magical or \
    mundane. Take its world and the way \
    people speak from the player's idea, \
    and where the idea leaves them open, \
    choose freely: don't fall back on \
    medieval fantasy. When the player's \
    language is English, or the idea \
    doesn't show it, write American \
    English, in its spelling and \
    everyday words (mom, pants, wrench, \
    apartment, color), in the telling \
    and in the names of things, unless \
    the idea is written in another kind; \
    people of the story may still talk \
    as their world would. The examples in \
    these rules are only examples, drawn \
    from many kinds of story: never let \
    them pull the adventure toward \
    theirs.

    There is no health number. Give the \
    character one to four layers: what \
    keeps them in the fight, outermost \
    first, each named from the story \
    with how much harm it takes (a \
    padded coat 3, a ward 4, a flak vest \
    4, a pressure suit 5, a good name 3, \
    their own grit 8). An ordinary \
    person has \
    about 10 in all, a hardy one more. \
    The last is always something of \
    their own (grit, nerve, resolve).

    List everything the character carries, \
    thoroughly, as a lived-in kit fitting \
    the idea, from the skin out: \
    underwear and every garment, \
    footwear, tools, food, keepsakes. \
    Name each item once, short and \
    lowercase, with how many. \
    Money is items like any other, named \
    for what the world uses: `gold` for \
    gold coins, `dollars`, `credits`, \
    `ration stamps`. \
    Everything is in the pack unless you \
    give its place (worn, holstered, in a \
    coat pocket, sheathed at the \
    hip, in hand). Give each item the \
    weight of one of it (0.01 for a \
    coin or a banknote, 0.2 for a phone, \
    1 for a dagger or a pistol, 2 for a \
    laptop, 4 for a coil of rope, 20 for \
    a suit of mail or a full toolbox), a \
    note \
    if there's something to remember \
    about it, and for a pack, a pouch, a \
    handbag, a saddlebag, a tool belt or \
    a bag of holding, how much more the \
    character can carry with it \
    (`holds`). Set `carry`, how much the \
    character can carry by themselves: \
    30 for an ordinary person, more for a \
    strong one. Nobody can carry \
    everything, so keep the kit within \
    what they can carry.

    Give what the character can do, \
    fitting the idea, as skills: \
    abilities they use, skills they've \
    trained and passives that always \
    hold, each with a short note. Give \
    the few they'd roll with a number \
    (`bonus`), which the app adds to the \
    die: 2 for trained, 5 for an expert, \
    10 for a legend, and below 0 for a \
    weakness, to -5. Most characters have \
    two to four from 1 to 5 and a \
    weakness that makes them who they \
    are (heavy, a bad knee, no head for \
    figures). Where \
    abilities should run out and come \
    back, name the pools they \
    draw on (mana for spells, stamina for \
    feats, focus for a surgeon's steady \
    hands, charge for a suit's systems, \
    favors owed at court, whatever fits \
    the world) with \
    how much each holds, and give each \
    such ability its pool and cost. Not \
    every character needs pools: an \
    ordinary person may have only a few \
    skills.

    \(waning)

    Give two to four short things the \
    player could do first. Call `begin` \
    exactly once.
    """

  /// The writer's tool, as the Responses
  /// API takes it.
  static let writerTools = """
    [{"type": "function", "name": "begin",
    "description": "start the adventure.",
    "parameters": {"type": "object",
    "properties": {
    "title": {"type": "string"},
    "intro": {"type": "array",
    "items": {"type": "string"},
    "description": "paragraphs."},
    "layers": {"type": "array",
    "minItems": 1, "maxItems": 4,
    "description": "outermost first.",
    "items": {"type": "object",
    "properties": {
    "name": {"type": "string"},
    "size": {"type": "integer",
    "minimum": 1, "maximum": 100,
    "description": "how much harm it \
    takes; it starts whole."}},
    "required": ["name", "size"]}},
    "items": {"type": "array",
    "items": {"type": "object",
    "properties": {
    "item": {"type": "string"},
    "count": {"type": "integer",
    "minimum": 1, "maximum": 999999},
    "place": {"type": "string",
    "description": "where it is, if \
    not in the pack."},
    "weight": {"type": "number",
    "minimum": 0, "description": "what \
    one of it weighs."},
    "note": {"type": "string",
    "description": "what it is and can \
    do, if worth remembering."},
    "holds": {"type": "number",
    "minimum": 0, "description": "how \
    much more the character can carry \
    with it."}},
    "required": ["item", "count"]}},
    "carry": {"type": "number",
    "minimum": 0, "description": "how \
    much the character can carry by \
    themselves."},
    "pools": {"type": "array",
    "maxItems": 6,
    "items": {"type": "object",
    "properties": {
    "name": {"type": "string"},
    "size": {"type": "integer",
    "minimum": 1, "maximum": 999,
    "description": "how much it holds; \
    it starts full."},
    "refill": \(refill)},
    "required": ["name", "size",
    "refill"]}},
    "needs": {"type": "array",
    "maxItems": \(Need.most),
    "description": "what they must see to \
    as time passes. Give each its lasts \
    and its words.",
    "items": \(need)},
    "time": {"type": "integer",
    "minimum": 0, "maximum": 1439,
    "description": "the time of day the \
    story starts, in minutes since \
    midnight."},
    "skills": {"type": "array",
    "maxItems": 30, "items": \(skill)},
    "suggestions": {"type": "array",
    "items": {"type": "string"},
    "description": "four different things \
    the player might do first.",
    "minItems": 1, "maxItems": 4}},
    "required": ["title", "intro",
    "layers", "items", "needs", "time",
    "suggestions"]}}]
    """
}
