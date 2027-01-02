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
    let functions = try offered(context)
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
      "content": asked(context),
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
    language, in a paragraph or two of \
    plain text, with no asterisks or other \
    marks for bold, italics or lists. Keep \
    to the story so far and the \
    character's sheet.

    \(world)

    Only the app rolls dice and changes the \
    character, through your tools. Before \
    telling the outcome of an action that \
    could fail, call `roll`. Call `change` \
    for anything the character gains, \
    spends, uses or loses.

    \(rolling)

    \(harm)

    \(fighting)

    \(searching)

    \(roaming)

    \(questing)

    \(gaming)

    \(returning)

    \(money)

    Everything the character has is in \
    their pack unless the sheet says where \
    it is. When the story moves something \
    (drawn, sheathed, holstered, held, \
    worn, pocketed, clipped to a belt, \
    balanced on their head, put away), \
    `move` it \
    there. Infer what the player means: if \
    they use something the scene offers \
    that they don't have yet, like a bell \
    in an open chest, a wrench on a \
    workbench or a pen on a desk, they \
    take it first \
    (`add` it, then `move` it, in one \
    `change`).

    Followers and allies who travel with \
    the character carry their own things, \
    listed under companions. `join` \
    someone when they start traveling \
    with the character, and `leave` when \
    they part (their things go with \
    them). For the things of anyone with a \
    sheet, give `who` on `add`, `use` and \
    `move`; leave `who` out for the \
    character's own. To hand something \
    over, take it from someone or loot \
    it, `use` it from one and `add` it to \
    the other in one `change`. When \
    someone gives or pays of their own \
    accord with what isn't on their sheet, \
    only `add` it, with who gave it in \
    `from`: the app takes it off them.

    \(growth)

    \(strengths)

    \(needing)

    \(carrying)

    Call `finish` once the turn is told, \
    with up to four short things the \
    player could do next (none if the \
    story has ended), and the `blows` it \
    ends on, if any do. \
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
    For a person or an animal give \
    `bond` too, what they are to the \
    character now (stranger, friend, \
    rival, sworn enemy, lover), and \
    update it when it changes; play them \
    by it. \
    Call one tool at a time: its result \
    comes back in the turn so far, with \
    the words you already wrote. Never \
    make up a roll. A call the app \
    refused is listed under Refused with \
    why, and changed nothing: the sheet is \
    right. The words you wrote with that \
    call were dropped, so they aren't \
    under You wrote. Call again with what \
    fits the sheet, or go on without it, \
    and write that part again so it \
    agrees with the sheet.
    """

  /// The game as the narrator sees it: the
  /// end of the story so far, the
  /// character with the turn's changes
  /// staged, and the turn so far.
  static func prompt(
    _ context: TurnContext
  ) -> String {
    let pending = context.pending
    let rolls = pending.rolls.map(\.summary)
    let changes = pending.effects
      .filter { !$0.isInner || $0.isGoing }
      .map(\.receipt)
    let told = pending.told
      .joined(separator: "\n\n")
    let refused = pending.refused
      .joined(separator: "; ")
    return """
      The story so far:
      \(story(context.save))

      The character: \
      \(sheet(context.staged))
      \(passing(
        context.save.lives,
        at: context.save.upkeep.clock
      ))

      The journal: \
      \(journal(context.save.journal))

      \(manner(context.save.style))

      \(quests(context))

      \(games(context.staged))

      The player: \(context.message)
      \(faded(context.save.upkeep.gone))
      \(handover(
        context.save, context.message
      ))
      \(stirring(context.save.mischief.stir))

      The turn so far:
      Rolls: \(rolls.joined(separator: "; "))
      Changes: \
      \(changes.joined(separator: "; "))
      \(trapped(pending.sprung))
      Refused: \(refused)
      You wrote: \
      \(told)
      """
  }
}

extension ChatGPT {
  /// The character: layers, items and
  /// lasting harm, needs and the clock,
  /// who's with them and who else is there,
  /// what they can do and how much they
  /// carry, and the place they're in.
  static func sheet(_ save: Save) -> String {
    """
    layers \(layers(save.layers)), items: \
    \(items(save.items)).
    Lasting harm: \
    \(lasting(save.conditions))
    \(upkeep(save.upkeep))
    Companions: \(party(save.party))
    Others here: \(party(save.here))
    Met before, not here now: \
    \(gone(save.others))
    \(place(save.world))
    \(stored(save))
    \(skills(save))
    \(load(save))
    """
  }

  /// `layers`, outermost first, each with
  /// what's left of what it holds.
  static func layers(
    _ layers: [Layer]
  ) -> String {
    guard layers.contains(where: {
      $0.now > 0
    }) else {
      return "none left (out of the fight)"
    }
    return layers.map {
      "\($0.name) \($0.now) of \($0.full)"
    }
    .joined(separator: ", ")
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

  /// Header names.
  private enum Header {
    static let auth = "Authorization"
    static let type = "Content-Type"
  }
}
