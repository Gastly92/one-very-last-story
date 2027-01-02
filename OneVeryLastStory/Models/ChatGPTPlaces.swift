import Foundation

/// The Keeper making places on the user's
/// ChatGPT plan (since 0.14.0), with one
/// tool, `lay`: a request of its own, never
/// told what the player is doing now.
extension ChatGPTReviewer {
  func building(
    _ site: Site
  ) async throws -> [Made] {
    let call = try await consult(
      "the Keeper"
    ) { model, token in
      try ChatGPT.consulting(
        ChatGPT.layingRules,
        ChatGPT.wanted(site),
        tools: ChatGPT.layTools,
        model: model,
        token: token
      )
    }
    return try Self.answer(
      call, quoted: false, with: Self.places
    )
  }

  /// The places `call` gives, or `ToolError`
  /// if it isn't `lay` or doesn't fit it.
  static func places(
    _ call: ToolCall
  ) throws -> [Made] {
    guard call.name == ChatGPT.lay else {
      throw ToolError.unknown(call.name)
    }
    guard let found = try? JSONDecoder()
      .decode(
        Laying.self, from: call.arguments
      )
    else {
      throw ToolError.invalid(call.name)
    }
    return found.places.compactMap(\.made)
  }
}

/// `lay`'s arguments.
private struct Laying: Decodable {
  let places: [ToolPlace]
}

extension ChatGPT {
  /// The Keeper's tool's name, for places.
  static let lay = "lay"

  /// What the Keeper is told when it makes
  /// places.
  static let layingRules = """
    You are the Keeper in a solo tabletop \
    adventure: you make the world and keep \
    it tidy, and take no one's side. The \
    story needs what's asked for at the \
    end. Make it from what the story has \
    told and what such a place would be \
    like in it. What the story has told is \
    true: never contradict it.

    \(world)

    A place has a short `name` of its own, \
    a `look` (two or three sentences: what \
    anyone there sees, hears and smells), \
    three to six `spots`, one to four \
    `exits`, and in `people` who's there \
    in plain sight, if anyone is, with who \
    they are. A spot is a thing or a \
    corner one could go through or use (a \
    hearth, a toolbox, the captain's desk, \
    the back seat of a car), named short \
    and unlike any other there or anyone \
    in the story. In its `note` goes what \
    anyone sees of it, small signs of \
    what's hidden included, never saying \
    what they mean. In `items` goes what's \
    on it or in it, few things, most of \
    them ordinary. Money is an item of its \
    own, with how much as its `count`, and \
    what someone here has to give is on \
    them, not in a spot. If something is \
    in the way (a lock, a stuck lid, a \
    ward, ice over a lake), give it as \
    `layers` with how much it takes: 2 for \
    a rusty latch, 6 for a good door, 15 \
    for a vault.

    Mark what can't be seen with `hidden`: \
    how hard it is to find for someone who \
    goes through that spot, from 2 to 25. \
    Under a cushion is 5, behind a loose \
    brick 12, where no one would think to \
    look 20. A trap is hidden too, with \
    `trap` true and a `die`: the harm it \
    does whoever goes through the spot and \
    misses it, 4 for a scratch to 12 for \
    what kills. Few places have one, only \
    where someone had a reason to set it. \
    Give what's hidden a `sign` if a \
    careful look round would show that \
    something's off there (scratches by \
    the hearth, a clean patch in the \
    dust). Most spots hide nothing, and \
    most places nothing that matters. What \
    the story can't go on without is never \
    hidden in one place only: leave a \
    second way to it. Don't make it easy \
    or hard for the player: put things \
    where they'd be.

    An exit's `sign` is what can be told \
    of it from this side (a damp stair \
    going down, music behind a door, the \
    road north), and `minutes` how long \
    the way takes. The place behind it \
    keeps that promise. Where you're told \
    what's really there, make it so, its \
    catch too, but never say it in what \
    can be seen.

    Under Afoot is what's going on in the \
    world, which the player may not know. \
    If a place is where one of those \
    happens, call it by that very name and \
    make it fit: who'd be there, what \
    they'd have, what they'd hide. Never \
    say in what can be seen what it means.

    Unseen places were made before, and \
    the player knows nothing of them. If \
    one fits what's asked for, use it: \
    give its name in `instead`, a `name` \
    and `look` that suit where it is now, \
    and leave out what stays as it was. \
    If none does, make a new one.

    Write in the story's language. Call \
    `lay` exactly once.
    """

  /// What `site` asks for, and the story so
  /// far, as the Keeper sees them.
  static func wanted(
    _ site: Site
  ) -> String {
    let save = site.save
    let unseen = site.spare.map {
      "\($0.name): \($0.look)"
    }
    return """
      The story so far:
      \(story(save))

      The journal: \(journal(save.journal))

      People: \
      \(party(save.party + save.others))
      \(place(save.world))
      Places they know: \
      \(save.world.places.filter(\.isSeen)
        .map(\.name)
        .joined(separator: "; "))
      Unseen places: \
      \(fitting(unseen, in: sheetShare)
        .joined(separator: "; "))

      \(afoot(save))

      \(need(site))
      """
  }

  /// What the Joker made so, for the Keeper.
  private static func bent(
    _ truth: String
  ) -> String {
    "What's really there: \(truth)"
  }

  /// What's asked for, in words.
  private static func need(
    _ site: Site
  ) -> String {
    switch site.need {
    case .here:
      return """
        Make the place the character is in \
        now, all of it, with what's hidden \
        there. Leave out `people`.
        """
    case .filling(let old):
      return """
        \(old.name) has only what can be \
        seen. Give it again, with every \
        spot by its very name, and in its \
        `items` only what's hidden there. \
        Its spots: \(party(old.spots))
        \(old.truth.map(bent) ?? "")
        """
    case .beyond(let exits):
      let signs = exits.map {
        """
        \($0.sign) (\($0.minutes) min) \
        \($0.truth.map(bent) ?? "")
        """
      }
      return """
        Make the place behind each of \
        these exits, with that exit's sign, \
        word for word, in `exit`. Give only \
        what can be seen, nothing hidden:
        \(signs.joined(separator: "\n"))
        """
    case .toward(let name):
      return """
        The character is on the way to \
        \(name). Make that place. Give only \
        what can be seen, nothing hidden, \
        and in `minutes` how far it is on \
        foot from where they are.
        """
    }
  }

  /// The Keeper's tool for places, as the
  /// Responses API takes it.
  static let layTools = """
    [{"type": "function", "name": "lay",
    "description": "give each place asked \
    for.",
    "parameters": {"type": "object",
    "properties": {
    "places": {"type": "array",
    "items": {"type": "object",
    "properties": {
    "exit": {"type": "string",
    "description": "the sign of the exit \
    it lies behind, if one was given."},
    "instead": {"type": "string",
    "description": "the name of the \
    unseen place it was, if it was one."},
    "name": {"type": "string"},
    "look": {"type": "string"},
    "minutes": {"type": "integer",
    "minimum": 0,
    "description": "only if asked: how far \
    it is on foot."},
    "spots": {"type": "array",
    "maxItems": \(Place.most),
    "items": \(spot)},
    "exits": {"type": "array",
    "maxItems": \(Place.most),
    "items": {"type": "object",
    "properties": {
    "sign": {"type": "string"},
    "minutes": {"type": "integer",
    "minimum": 0}},
    "required": ["sign", "minutes"]}},
    "people": {"type": "array",
    "maxItems": \(Place.most),
    "items": {"type": "object",
    "properties": {
    "name": {"type": "string"},
    "count": {"type": "integer",
    "minimum": 1},
    "note": {"type": "string"}},
    "required": ["name", "note"]}}},
    "required": ["name", "look"]}}},
    "required": ["places"]}}]
    """

  /// One spot's schema (`ToolSpot`).
  private static let spot = """
    {"type": "object", "properties": {
    "name": {"type": "string"},
    "note": {"type": "string"},
    "layers": {"type": "array",
    "maxItems": 3,
    "description": "what's in the way, \
    outermost first.",
    "items": {"type": "object",
    "properties": {
    "name": {"type": "string"},
    "size": {"type": "integer",
    "minimum": 1, "maximum": 100}},
    "required": ["name", "size"]}},
    "items": {"type": "array",
    "items": {"type": "object",
    "properties": {
    "item": {"type": "string"},
    "count": {"type": "integer",
    "minimum": 1, "maximum": 999999},
    "weight": {"type": "number",
    "minimum": 0},
    "note": {"type": "string"},
    "hidden": {"type": "integer",
    "minimum": 2, "maximum": 25,
    "description": "how hard it is to \
    find. Leave out if it can be seen."},
    "trap": {"type": "boolean",
    "description": "true only for a trap, \
    which hurts whoever misses it."},
    "die": {"type": "integer",
    "enum": [4, 6, 8, 10, 12, 20],
    "description": "for a trap: its harm \
    die. Leave out for anything else."},
    "sign": {"type": "string",
    "description": "what a careful look \
    round shows of it, if anything."}},
    "required": ["item", "count"]}}},
    "required": ["name", "note"]}
    """
}
