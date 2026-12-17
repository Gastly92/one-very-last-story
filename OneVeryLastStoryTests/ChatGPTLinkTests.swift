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

  private func link(
    _ account: ChatGPTAccount,
    problem: SignInProblem? = nil,
    model: String? = nil
  ) -> ChatGPTLink {
    ChatGPTLink(
      account: account,
      defaults: defaults,
      problem: problem,
      model: model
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
      settings.model, "GPT Test"
    )
  }

  /// A model name that can't be looked up
  /// keeps the last one, and the sign-in
  /// and the live narrator stay on.
  func testLoadModel() async {
    defaults.set(
      true, forKey: Narrators.liveKey
    )
    let settings = link(
      .fake(.signedIn()), model: "Kept"
    )
    await settings.loadModel()
    XCTAssertEqual(settings.model, "Kept")
    XCTAssertNotNil(settings.session)
    XCTAssertTrue(
      defaults.bool(
        forKey: Narrators.liveKey
      )
    )
  }

  /// A sign-in that ended (here a refresh
  /// ChatGPT refused for good) shows as
  /// signed out, with the live narrator
  /// off; so does one gone before Settings
  /// opens.
  func testSignInEnded() async {
    defaults.set(
      true, forKey: Narrators.liveKey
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
      model: "GPT Test"
    )
    XCTAssertNotNil(settings.session)
    await settings.loadModel()
    XCTAssertNil(settings.session)
    XCTAssertNil(settings.model)
    XCTAssertFalse(
      defaults.bool(
        forKey: Narrators.liveKey
      )
    )
    defaults.set(
      true, forKey: Narrators.liveKey
    )
    _ = link(.fake())
    XCTAssertFalse(
      defaults.bool(
        forKey: Narrators.liveKey
      )
    )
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

  /// Signing out turns the live narrator
  /// off, and says if ChatGPT didn't
  /// confirm it.
  func testSignOut() async {
    defaults.set(
      true, forKey: Narrators.liveKey
    )
    let settings = link(
      .fake(
        .signedIn(),
        FakeTransport(
          [.discovery, Reply(lines: [])]
        )
      ),
      model: "GPT Test"
    )
    XCTAssertNotNil(settings.session)
    await settings.signOut()
    XCTAssertNil(settings.session)
    XCTAssertNil(settings.model)
    XCTAssertNil(settings.problem)
    let live = defaults.bool(
      forKey: Narrators.liveKey
    )
    XCTAssertFalse(live)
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
