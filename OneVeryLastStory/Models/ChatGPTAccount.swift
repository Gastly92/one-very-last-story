import Foundation

/// The user's ChatGPT sign-in, kept in a
/// `Vault`: finishes a sign-in, hands the
/// narrator a fresh access token
/// (refreshing one at a time), and signs
/// out.
actor ChatGPTAccount: ChatGPTAccess {
  nonisolated let vault: any Vault
  let transport: any Transport
  let now: @Sendable () -> Date
  /// The refresh under way, which other
  /// callers for the same session wait for.
  private var refreshing: Refresh?

  init(
    vault: any Vault,
    transport: any Transport,
    now: @escaping @Sendable () -> Date
  ) {
    self.vault = vault
    self.transport = transport
    self.now = now
  }

  /// What's kept, giving this install its
  /// ID the first time.
  nonisolated func stored() -> Credentials {
    let kept = vault.read().flatMap {
      try? JSONDecoder().decode(
        Credentials.self, from: $0
      )
    }
    if let kept {
      return upgraded(kept)
    }
    let fresh = Credentials(
      host: HostID.make()
    )
    save(fresh)
    return fresh
  }

  nonisolated func save(
    _ credentials: Credentials
  ) {
    vault.write(
      try? JSONEncoder().encode(credentials)
    )
  }

  /// Who's signed in, if anyone.
  nonisolated var session: Session? {
    stored().session
  }

  nonisolated var isSignedIn: Bool {
    session != nil
  }

  /// A new try at signing in.
  func attempt() -> Attempt {
    let kept = stored()
    return Attempt(
      client: kept.client, host: kept.host
    )
  }

  /// Finishes `attempt` with the answer the
  /// browser came back to, `url`.
  func finish(
    _ url: URL,
    _ attempt: Attempt
  ) async throws {
    let grant = try attempt.grant(from: url)
    var kept = stored()
    kept.client = grant.client
    save(kept)
    let reply = try await post(
      SignIn.exchange(grant, attempt)
    )
    guard reply.grants(SignIn.planScope)
    else {
      throw SignInError.notAllowed
    }
    guard let id = reply.idToken,
      let refresh = reply.refreshToken
    else {
      throw SignInError.badToken
    }
    let found = try await discovery()
    let keys: KeySet = try await json(
      found.jwksUri
    )
    try SignIn.verify(id, keys: keys)
    let who = try SignIn.identity(
      id,
      client: grant.client,
      nonce: attempt.nonce,
      now: now()
    )
    kept.session = Session(
      client: grant.client,
      access: reply.accessToken,
      refresh: refresh,
      expiry: expiry(reply),
      email: who.email
    )
    save(kept)
  }

  /// An access token good for at least a
  /// minute more. A refresh that ends after
  /// a sign-out reads as signed out; one
  /// that ends after a new sign-in ends the
  /// caller's work (`Stale`), so a turn
  /// started on one account never goes on
  /// with another.
  func token() async throws -> String {
    guard let session else {
      throw ChatGPTError.signedOut
    }
    let left = session.expiry
      .timeIntervalSince(now())
    guard left < 60 else {
      return session.access
    }
    do {
      return try await refreshed(session)
        .access
    } catch Stale.session
      where self.session == nil {
      throw ChatGPTError.signedOut
    }
  }

  /// `session`, refreshed: joins the
  /// refresh under way for it, or starts
  /// one.
  private func refreshed(
    _ session: Session
  ) async throws -> Session {
    if let refreshing,
      refreshing.from == session {
      return try await refreshing.task.value
    }
    let task = Task {
      try await refresh(session)
    }
    refreshing = Refresh(
      from: session, task: task
    )
    defer {
      if refreshing?.task == task {
        refreshing = nil
      }
    }
    return try await task.value
  }

  /// Signs out: forgets the tokens (keeping
  /// the IDs) and revokes the refresh
  /// token. Whether ChatGPT confirmed it.
  func signOut() async -> Bool {
    var kept = stored()
    guard let ending = kept.session else {
      return true
    }
    kept.session = nil
    save(kept)
    return await revoke(ending)
  }

  /// The display name of the model turns
  /// use: the first the account lists.
  func model() async throws -> String {
    let access = try await token()
    return try await ChatGPT.firstModel(
      token: access, transport: transport
    ).displayName
  }

  /// `old`, refreshed. Tokens that are gone
  /// for good are forgotten: sign in again.
  private func refresh(
    _ old: Session
  ) async throws -> Session {
    let reply: TokenReply
    do {
      reply = try await post(
        SignIn.refresh(
          old.refresh, client: old.client
        )
      )
    } catch SignInError.expired {
      try current(old)
      var kept = stored()
      kept.session = nil
      save(kept)
      throw ChatGPTError.signedOut
    }
    try current(old)
    var fresh = old
    fresh.access = reply.accessToken
    fresh.refresh = reply.refreshToken
      ?? old.refresh
    fresh.expiry = expiry(reply)
    var kept = stored()
    kept.session = fresh
    save(kept)
    return fresh
  }

  /// Throws unless `old` is still the
  /// session kept: a sign-out or a new
  /// sign-in while it was refreshing leaves
  /// the refresh's answer unused.
  private func current(
    _ old: Session
  ) throws {
    guard session == old else {
      throw Stale.session
    }
  }

  /// Revokes `ending`'s refresh token,
  /// trying again after a network or
  /// server failure: whether ChatGPT
  /// confirmed it.
  private func revoke(
    _ ending: Session
  ) async -> Bool {
    for pause in [0, 500, 1000] {
      try? await Task.sleep(
        for: .milliseconds(pause)
      )
      let status = (
        try? await revokeOnce(ending)
      ) ?? 500
      guard status >= 500 else {
        return status == 200
      }
    }
    return false
  }

  /// One try at revoking `ending`: the
  /// answer's status.
  private func revokeOnce(
    _ ending: Session
  ) async throws -> Int {
    let found = try await discovery()
    let (status, _) = try await fetch(
      SignIn.revoke(
        ending.refresh,
        client: ending.client,
        at: found.revocationEndpoint
      )
    )
    return status
  }

  private func expiry(
    _ reply: TokenReply
  ) -> Date {
    now().addingTimeInterval(reply.expiresIn)
  }
}

private extension ChatGPTAccount {
  /// `kept`, with an install ID kept in
  /// 0.5.1's bare form put in the form
  /// plan use takes, and saved.
  nonisolated func upgraded(
    _ kept: Credentials
  ) -> Credentials {
    var fixed = kept
    fixed.host = HostID.fixed(kept.host)
    if fixed != kept {
      save(fixed)
    }
    return fixed
  }
}

/// Talking to ChatGPT's sign-in server.
private extension ChatGPTAccount {
  /// Where ChatGPT lists its endpoints.
  func discovery() async throws
    -> Discovery {
    try await json(
      ChatGPT.url(
        SignIn.auth + SignIn.discovery
      )
    )
  }

  /// The JSON document at `url`.
  func json<Document: Decodable>(
    _ url: URL
  ) async throws -> Document {
    let (_, body) = try await fetch(
      URLRequest(url: url)
    )
    return try SignIn.decoder.decode(
      Document.self, from: Data(body.utf8)
    )
  }

  /// The token endpoint's answer to
  /// `request`.
  func post(
    _ request: URLRequest
  ) async throws -> TokenReply {
    let (status, body) = try await fetch(
      request
    )
    guard (200..<300).contains(status) else {
      throw SignIn.failure(
        status: status, body: body
      )
    }
    return try SignIn.decoder.decode(
      TokenReply.self, from: Data(body.utf8)
    )
  }

  /// The answer's status and body.
  func fetch(
    _ request: URLRequest
  ) async throws -> (Int, String) {
    var body = ""
    let status = try await transport.send(
      request
    ) { _, line in
      body += line + "\n"
    }
    return (status, body)
  }
}

/// A refresh under way, and the session it
/// started from.
private struct Refresh {
  let from: Session
  let task: Task<Session, any Error>
}

/// A refresh whose session was signed out
/// or replaced while it ran.
private enum Stale: Error {
  case session
}
