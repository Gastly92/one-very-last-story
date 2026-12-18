import AuthenticationServices
@testable import OneVeryLastStory
import XCTest

/// Settings' sign-in, with a browser that
/// does what the user would.
@MainActor
final class ChatGPTLinkTests: XCTestCase {
  private let defaults = UserDefaults(
    suiteName: "ChatGPTLinkTests"
  ) ?? .standard

  /// Two models to pick from.
  private let listed = ["a", "b"].map {
    ListedModel(
      slug: $0,
      displayName: $0.uppercased(),
      visibility: "list"
    )
  }

  /// The second account's one model.
  private static let other = Reply(
    lines: [
      """
      {"models": [{"slug": "other", \
      "display_name": "Other", \
      "visibility": "list"}]}
      """,
    ]
  )

  private func link(
    _ account: ChatGPTAccount,
    problem: SignInProblem? = nil,
    models: [ListedModel] = []
  ) -> ChatGPTLink {
    ChatGPTLink(
      account: account,
      defaults: defaults,
      problem: problem,
      models: models
    )
  }

  /// The picked slug kept in settings.
  private var kept: String? {
    defaults.string(
      forKey: Narrators.modelKey
    )
  }

  /// The user signs in on ChatGPT's page,
  /// which sends the browser back to the
  /// phone; the app closes the page.
  func testSignIn() async {
    let transport = FakeTransport([])
    let account = ChatGPTAccount.fake(
      nil, transport
    )
    let settings = link(
      account, problem: .failed
    )
    XCTAssertNil(settings.session)
    let closed = Flag()
    await settings.signIn { page in
      let asked = query(page)
      let nonce = asked["nonce"] ?? ""
      let state = asked["state"] ?? ""
      for reply in [
        .tokens(nonce: nonce),
        .discovery, .keys, .models,
      ] as [Reply] {
        await transport.replies.add(reply)
      }
      _ = await visit(
        "/auth/callback?code=c"
          + "&state=\(state)"
          + "&client_id=oaiapp_test"
      )
      do {
        // The page stays open until the
        // app closes it.
        try await Task.sleep(
          for: .seconds(30)
        )
      } catch {
        closed.isOn = true
        throw error
      }
    }
    XCTAssertTrue(closed.isOn)
    XCTAssertNil(settings.problem)
    XCTAssertFalse(settings.isBusy)
    XCTAssertEqual(
      settings.session?.name,
      "player@example.com"
    )
    XCTAssertEqual(
      settings.model, "gpt-test"
    )
  }

  /// Models that can't be looked up keep
  /// the last ones, and the sign-in and
  /// the pick stay.
  func testLoadModels() async {
    defaults.set(
      "b", forKey: Narrators.modelKey
    )
    let settings = link(
      .fake(.signedIn()), models: listed
    )
    await settings.loadModels()
    XCTAssertEqual(settings.models, listed)
    XCTAssertEqual(settings.model, "b")
    XCTAssertNotNil(settings.session)
    XCTAssertEqual(kept, "b")
  }

  /// A pick is kept and used while it's
  /// listed; else turns use the first.
  func testChoose() {
    defaults.removeObject(
      forKey: Narrators.modelKey
    )
    let settings = link(
      .fake(.signedIn()), models: listed
    )
    XCTAssertEqual(settings.model, "a")
    settings.choose("b")
    XCTAssertEqual(settings.model, "b")
    XCTAssertEqual(kept, "b")
    settings.choose("gone")
    XCTAssertEqual(settings.model, "a")
  }

  /// A sign-in that ended (here a refresh
  /// ChatGPT refused for good) shows as
  /// signed out, with no models or pick;
  /// so does one gone before Settings
  /// opens.
  func testSignInEnded() async {
    defaults.set(
      "b", forKey: Narrators.modelKey
    )
    let soon = Session.sample(
      expiry: testNow.addingTimeInterval(30)
    )
    let settings = link(
      .fake(
        .signedIn(soon),
        FakeTransport(
          [.oauth(400, "invalid_grant")]
        )
      ),
      models: listed
    )
    XCTAssertNotNil(settings.session)
    await settings.loadModels()
    XCTAssertNil(settings.session)
    XCTAssertTrue(settings.models.isEmpty)
    XCTAssertNil(kept)
    defaults.set(
      "b", forKey: Narrators.modelKey
    )
    _ = link(.fake())
    XCTAssertNil(kept)
  }

  /// A model lookup that comes back after
  /// signing out and in to another account
  /// is dropped, so the picker lists the
  /// new account's models.
  func testLateModels() async {
    defaults.removeObject(
      forKey: Narrators.modelKey
    )
    let rest = FakeTransport(
      [.discovery, Reply(lines: [])]
    )
    let transport = HeldTransport(rest: rest)
    let settings = link(
      .fake(.signedIn(), transport)
    )
    let late = Task {
      await settings.loadModels()
    }
    await transport.gate.arrived()
    await settings.signOut()
    await settings.signIn { page in
      let asked = query(page)
      let nonce = asked["nonce"] ?? ""
      let state = asked["state"] ?? ""
      for reply in [
        .tokens(nonce: nonce),
        .discovery, .keys, Self.other,
      ] as [Reply] {
        await rest.replies.add(reply)
      }
      _ = await visit(
        "/auth/callback?code=c"
          + "&state=\(state)"
          + "&client_id=oaiapp_test"
      )
      try await Task.sleep(for: .seconds(30))
    }
    XCTAssertEqual(settings.model, "other")
    await transport.gate.open()
    await late.value
    XCTAssertNotNil(settings.session)
    XCTAssertEqual(
      settings.models.map(\.slug), ["other"]
    )
    XCTAssertEqual(settings.model, "other")
  }

  /// Closing the page, or saying no, isn't
  /// a problem; anything else is.
  func testClosed() async {
    let settings = link(.fake())
    await settings.signIn { _ in
      throw ASWebAuthenticationSessionError(
        .canceledLogin
      )
    }
    XCTAssertNil(settings.problem)
    await settings.signIn { _ in
      // The page closed by itself.
    }
    XCTAssertNil(settings.problem)
    await settings.signIn { _ in
      throw URLError(.badServerResponse)
    }
    XCTAssertEqual(settings.problem, .failed)
    XCTAssertNil(settings.session)
  }

  /// An answer that doesn't finish the
  /// sign-in.
  func testRefused() async {
    let settings = link(.fake())
    await settings.signIn { _ in
      _ = await visit("/auth/callback?a=b")
      try await Task.sleep(for: .seconds(30))
    }
    XCTAssertEqual(settings.problem, .failed)
  }

  /// Signing out forgets the models and
  /// the pick, and says if ChatGPT didn't
  /// confirm it.
  func testSignOut() async {
    defaults.set(
      "b", forKey: Narrators.modelKey
    )
    let settings = link(
      .fake(
        .signedIn(),
        FakeTransport(
          [.discovery, Reply(lines: [])]
        )
      ),
      models: listed
    )
    XCTAssertNotNil(settings.session)
    await settings.signOut()
    XCTAssertNil(settings.session)
    XCTAssertTrue(settings.models.isEmpty)
    XCTAssertNil(settings.problem)
    XCTAssertNil(kept)
    let offline = link(.fake(.signedIn()))
    await offline.signOut()
    XCTAssertEqual(
      offline.problem, .unconfirmed
    )
  }

  /// The real browser sheet gets ChatGPT's
  /// page and the app's scheme.
  func testBrowse() async throws {
    let browser = FakeBrowser()
    let page = try XCTUnwrap(
      URL(string: SignIn.home)
    )
    try await ChatGPTLink.browse(
      in: browser
    )(page)
    XCTAssertEqual(browser.pages, [page])
    XCTAssertEqual(
      browser.schemes, [SignIn.scheme]
    )
  }

  /// What each problem means, and says.
  func testProblems() {
    let quiet: [any Error] = [
      CancellationError(),
      SignInError.declined,
    ]
    for error in quiet {
      XCTAssertNil(SignInProblem(error))
    }
    XCTAssertEqual(
      SignInProblem(SignInError.notAllowed),
      .notAllowed
    )
    XCTAssertEqual(
      SignInProblem(SignInError.badState),
      .failed
    )
    let all: [SignInProblem] = [
      .failed, .notAllowed, .unconfirmed,
    ]
    XCTAssertEqual(
      Set(all.map(\.message)).count, 3
    )
  }
}

/// A browser sheet that returns at once.
@MainActor
private final class FakeBrowser: Browser {
  var pages: [URL] = []
  var schemes: [String] = []

  func authenticate(
    using url: URL,
    callbackURLScheme: String,
    preferredBrowserSession _:
      BrowserSession?
  ) -> URL {
    pages.append(url)
    schemes.append(callbackURLScheme)
    return url
  }
}

/// Whether something happened.
@MainActor
private final class Flag {
  var isOn = false
}

/// Holds the first request (a model
/// lookup) until the test opens `gate`,
/// then lists `gpt-test`; `rest` answers
/// the others.
private struct HeldTransport: Transport {
  let gate = Gate()
  let rest: FakeTransport

  func send(
    _ request: URLRequest,
    line: (Int, String) throws -> Void
  ) async throws -> Int {
    guard await gate.takeFirst() else {
      return try await rest.send(
        request, line: line
      )
    }
    await gate.hold()
    for text in Reply.models.lines {
      try line(200, text)
    }
    return 200
  }
}

/// Where `HeldTransport` waits.
private actor Gate {
  typealias Wake = CheckedContinuation<
    Void, Never
  >

  private var isFirst = true
  private var isHeld = false
  private var held: Wake?
  private var waiting: Wake?

  /// True only for the first request.
  func takeFirst() -> Bool {
    defer { isFirst = false }
    return isFirst
  }

  /// Waits until `open`.
  func hold() async {
    isHeld = true
    waiting?.resume()
    waiting = nil
    await withCheckedContinuation {
      held = $0
    }
  }

  /// Returns once a request is held.
  func arrived() async {
    guard !isHeld else {
      return
    }
    await withCheckedContinuation {
      waiting = $0
    }
  }

  /// Lets the held request answer.
  func open() {
    held?.resume()
    held = nil
  }
}
