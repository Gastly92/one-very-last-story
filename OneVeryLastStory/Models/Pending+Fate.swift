extension Pending {
  /// Takes the judge's ruling on the harm
  /// that ended the turn as `ending` tells:
  /// the narrator is asked again, to tell
  /// how it ends. Spared, the character has
  /// one left in their innermost layer, and
  /// a harm that lasts if there's room.
  mutating func sentence(
    _ fate: Fate,
    _ ending: Ending,
    on save: Save
  ) {
    told = ending.text
    draft = nil
    toll?.draft = ending
    toll?.fate = fate
    guard !fate.isDead else {
      return
    }
    let sheet = try? save.applying(effects)
    if let last = sheet?.layers.last {
      toll?.effects.append(
        .layer(
          .heal(layer: last.name, amount: 1)
        )
      )
    }
    if let lasting = fate.condition?.slowed,
      (try? sheet?.applying(
        [.afflict(lasting)]
      )) != nil {
      toll?.effects.append(
        .afflict(lasting)
      )
    }
  }

  /// `ending`, told after the judge ruled,
  /// joined to the turn as it was told
  /// before: a final ruling leaves nothing
  /// to do next, and one that spares the
  /// character always something.
  func concluding(
    _ ending: Ending,
    on save: Save
  ) throws -> Ending {
    guard let old = toll?.draft,
      let fate = toll?.fate
    else { return ending }
    guard ending.text.count
      > old.text.count
    else {
      throw Refused(
        note: """
          `finish`: tell how it ends first
          """,
        cause: TurnError.overstepped
      )
    }
    let next = [
      ending.suggestions,
      old.suggestions,
      save.suggestions,
    ].first { !$0.isEmpty }
    return Ending(
      text: ending.text,
      suggestions: fate.isDead
        ? [] : next ?? [],
      scene: ending.scene,
      gist: ending.gist ?? old.gist,
      met: (old.met ?? [])
        + (ending.met ?? []),
      fallen: ending.fallen
    )
  }
}
