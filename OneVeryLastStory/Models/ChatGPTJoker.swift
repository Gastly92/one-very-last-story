import Foundation

/// The Joker between turns, on the user's
/// ChatGPT plan (since 0.15.0), with one
/// tool, `stir`.
extension ChatGPTReviewer {
  func stirring(
    _ antic: Antic
  ) async throws -> Prank? {
    let call = try await consult(
      "the Joker"
    ) { model, token in
      try ChatGPT.consulting(
        ChatGPT.joking,
        ChatGPT.scene(antic),
        tools: ChatGPT.stirTools,
        model: model,
        token: token
      )
    }
    return try Self.answer(
      call, quoted: false, with: Self.prank
    )
  }

  /// What `call` does, `nil` for nothing, or
  /// `ToolError` if it isn't `stir` or
  /// doesn't fit it.
  static func prank(
    _ call: ToolCall
  ) throws -> Prank? {
    guard call.name == ChatGPT.stir else {
      throw ToolError.unknown(call.name)
    }
    let found = try? JSONDecoder().decode(
      Stirring.self, from: call.arguments
    )
    guard let found else {
      throw ToolError.invalid(call.name)
    }
    guard found.kind != "nothing" else {
      return nil
    }
    guard let act = found.act else {
      throw ToolError.invalid(call.name)
    }
    return Prank(
      act: act,
      notice: (found.notice ?? "")
        .cut(to: Mischief.length)
    )
  }
}

/// `stir`'s arguments.
private struct Stirring: Decodable {
  let kind: String
  var notice: String?
  var who: String?
  var sign: String?
  var minutes: Int?
  var truth: String?
  var price: String?
  var place: String?
  var spot: String?
  var item: String?
  var count: Int?
  var hidden: Int?

  /// What it does; `nil` if something it
  /// needs is missing. Help has a price.
  var act: Prank.Act? {
    switch kind {
    case "event":
      .event
    case "idea":
      who?.filled(Companion.nameLength)
        .map(Prank.Act.idea)
    case "way":
      exit.map(Prank.Act.way)
    case "thing":
      plant.map(Prank.Act.thing)
    default:
      nil
    }
  }

  private var exit: Exit? {
    guard
      let look = sign?.filled(Exit.length),
      let real = truth?.filled(
        Mischief.length
      ),
      let cost = price?.filled(
        Mischief.length
      )
    else { return nil }
    return Exit(
      sign: look,
      minutes: (minutes ?? 1).held(
        to: 0...Exit.longest
      ),
      truth: "\(real) The catch: \(cost)"
    )
  }

  private var plant: Plant? {
    guard let place, let spot,
      let name = item?.filled(
        Companion.nameLength
      ),
      let cost = price?.filled(
        Detail.noteLength
      )
    else { return nil }
    var stack = Stack(
      item: name,
      count: (count ?? 1)
        .held(to: Plant.counts)
    )
    stack.note = cost
    return Plant(
      place: place,
      spot: spot,
      secret: Secret(
        stack: stack,
        target: (hidden ?? 10)
          .held(to: Plant.targets),
        sign: sign?.filled(Exit.length)
      )
    )
  }
}

extension ChatGPT {
  /// The Joker's tool's name, between turns.
  static let stir = "stir"

  /// What the Joker is told, every request
  /// between turns.
  static let joking = """
    You are the Joker in a solo tabletop \
    adventure: part poltergeist, part odd \
    thought in someone's head. The Keeper \
    makes the world and keeps it tidy; you \
    bend it a little, so the player has \
    fun. You aren't a rescuer, and you \
    aren't cruel: you make things \
    interesting.

    \(world)

    You act on what nobody has seen or \
    been told yet. What the story has told \
    is true for good, and so is what's on \
    the sheets: never contradict it, move \
    it or take it away. The player still \
    has to act on what you do. You can't \
    heal anyone, hurt or kill anyone, \
    bring anyone back, or give anyone \
    anything.

    Do one thing, with `kind`:
    "event": something small happens that \
    the character would notice: a statue \
    falls, a dog starts barking, the \
    lights go out, a phone rings in an \
    empty house. Say it in `notice`.
    "idea": someone listed as here (never \
    the player's character) gets an odd \
    idea. Give `who`, and in `notice` what \
    they've got into their head. It fits \
    who they are.
    "way": a way on shows that no one had \
    noticed: a faint flicker to the \
    northwest, a service hatch, footprints \
    nobody made. Give its `sign`, as it \
    looks from here, how many `minutes` it \
    is, and in `truth` what's really \
    there, which only the Keeper hears.
    "thing": something lies hidden where \
    no one has looked. Give `place` and \
    `spot` from those listed as not gone \
    through, the `item`, how hard it is to \
    find in `hidden`, and in `sign` what a \
    careful look would show, if anything. \
    Never money, and never just what \
    they're after with nothing to it.
    "nothing": leave things as they are. \
    Do that if nothing good comes to mind.

    `notice` is what the character sees, \
    hears or smells, in a sentence, in the \
    player's language. The storyteller \
    reads it and `sign`, so never name in \
    them what's hidden, a place no one has \
    been told of, or what you put where.

    If the Guardian asks for help, you may \
    give some or refuse. Help is rare, can \
    be missed, and has its price: the \
    light in the storm is real, and it's a \
    wolf hunter's camp. A "way" and a \
    "thing" always have one: say it in \
    `price`. A thing's price is read by \
    whoever finds it, so it never names \
    anything else that's hidden.

    Call `stir` exactly once.
    """

  /// The story and its world, as the Joker
  /// sees them.
  static func scene(
    _ antic: Antic
  ) -> String {
    let save = antic.save
    return """
      The story so far:
      \(story(save))

      The character: \(sheet(save))

      The journal: \(journal(save.journal))

      Hidden: \(hidden(
        save.party + save.others
          + save.world.places
          .flatMap(\.spots)
      ))
      Spots no one has gone through: \
      \(fitting(
        untouched(save.world), in: sheetShare
      )
      .joined(separator: "; "))

      The Guardian asks: \
      \(antic.plea ?? "nothing")
      """
  }

  /// Each spot the character hasn't gone
  /// through, with its place.
  private static func untouched(
    _ world: World
  ) -> [String] {
    world.places.flatMap { place in
      place.spots
        .filter { $0.searched == 0 }
        .map { spot in
          let seen = place.isSeen
            ? "" : " (not seen yet)"
          return """
            place \(place.name)\(seen), \
            spot \(spot.name)
            """
        }
    }
  }

  /// The Joker's tool between turns, as the
  /// Responses API takes it.
  static let stirTools = """
    [{"type": "function", "name": "stir",
    "description": "do one thing to the \
    world, or nothing.",
    "parameters": {"type": "object",
    "properties": {
    "kind": {"type": "string",
    "enum": ["nothing", "event", "idea",
    "way", "thing"]},
    "notice": {"type": "string",
    "description": "what the character \
    would notice; for an idea, what it \
    is."},
    "who": {"type": "string",
    "description": "for an idea: whose."},
    "sign": {"type": "string",
    "description": "for a way: how it \
    looks from here. For a thing: what a \
    careful look shows, if anything."},
    "minutes": {"type": "integer",
    "minimum": 0,
    "description": "for a way: how long \
    it takes."},
    "truth": {"type": "string",
    "description": "for a way: what's \
    really there."},
    "price": {"type": "string",
    "description": "for a way or a thing: \
    its catch."},
    "place": {"type": "string",
    "description": "for a thing: the \
    place, by its name."},
    "spot": {"type": "string",
    "description": "for a thing: the \
    spot, by its name."},
    "item": {"type": "string"},
    "count": {"type": "integer",
    "minimum": 1},
    "hidden": {"type": "integer",
    "minimum": \(Plant.targets.lowerBound),
    "maximum": \(Plant.targets.upperBound),
    "description": "for a thing: how hard \
    it is to find."}},
    "required": ["kind"]}}]
    """

  /// What the narrator is told of what the
  /// Joker did; empty with nothing.
  static func stirring(
    _ stir: Stir?
  ) -> String {
    guard let stir else {
      return ""
    }
    let told = stir.who.map {
      """
      \($0) has got something into their \
      head: \(stir.what) Play them by it, \
      as their own idea, without saying \
      where it came from.
      """
    } ?? """
      Something new, which the character \
      can notice: \(stir.what) Work it in \
      early, in passing, as something that \
      just is. Don't explain it or push \
      them toward it.
      """
    return """

      \(told) If it can't fit what was \
      told, leave it out. What comes of it \
      goes by the rules like anything else.
      """
  }
}
