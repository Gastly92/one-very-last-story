import Foundation
import Observation

/// Settings' ChatGPT sign-in: who's signed
/// in, signing in through the browser, and
/// signing out.
@MainActor
@Observable
final class ChatGPTLink {
  /// Opens ChatGPT's sign-in page; returns
  /// or throws once the page is closed (or
  /// the task is cancelled).
  typealias Browse = @MainActor (URL)
    async throws -> Void

  private(set) var session: Session?
  private(set) var isBusy = false
  private(set) var problem: SignInProblem?
  /// The name of the model turns use, once
  /// looked up.
  private(set) var model: String?
  private let account: ChatGPTAccount
  private let defaults: UserDefaults

  init(
    account: ChatGPTAccount,
    defaults: UserDefaults,
    problem: SignInProblem?,
    model: String?
  ) {
    self.account = account
    self.defaults = defaults
    self.problem = problem
    self.model = model
    reconcile()
  }

  /// Signs in: opens the page with
  /// `browse`, and closes it once the
  /// answer comes back to the phone.
  func signIn(with browse: @escaping Browse)
    async {
    isBusy = true
    problem = nil
    defer { isBusy = false }
    do {
      let attempt = await account.attempt()
      let page = try attempt.page()
      let loopback = try Loopback()
      try await loopback.start()
      let visit = Task {
        try await browse(page)
      }
      let answer = Task {
        let url = try await loopback
          .callback()
        visit.cancel()
        return url
      }
      let closed = await visit.result
      answer.cancel()
      guard let url = try? await answer.value
      else {
        problem = closed.problem
        return
      }
      try await account.finish(url, attempt)
      session = account.session
      await loadModel()
    } catch {
      problem = SignInProblem(error)
    }
  }

  /// Signs out, and turns the live narrator
  /// off.
  func signOut() async {
    isBusy = true
    defer { isBusy = false }
    defaults.set(
      false, forKey: Narrators.liveKey
    )
    let confirmed = await account.signOut()
    session = nil
    model = nil
    problem = confirmed ? nil : .unconfirmed
  }

  /// Looks up the model's name, keeping
  /// the last one found if it can't (and
  /// catching up if the sign-in ended).
  func loadModel() async {
    let found = try? await account.model()
    reconcile()
    if let found {
      model = found
    }
  }

  /// Shows the sign-in as it's kept. Once
  /// it's gone (signed out, or refused for
  /// good on a refresh, even one a turn
  /// started), the live narrator's switch
  /// goes off too; a passing failure keeps
  /// both.
  private func reconcile() {
    session = account.session
    guard session == nil else {
      return
    }
    model = nil
    defaults.set(
      false, forKey: Narrators.liveKey
    )
  }
}

private extension Result {
  /// What Settings says about how the page
  /// closed.
  var problem: SignInProblem? {
    guard case .failure(let error) = self
    else {
      return nil
    }
    return SignInProblem(error)
  }
}
