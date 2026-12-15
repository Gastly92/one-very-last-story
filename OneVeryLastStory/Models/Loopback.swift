import Foundation
import Network

/// Takes the sign-in's answer on the phone's
/// own address (`SignIn.redirect`), where
/// ChatGPT sends the browser once the user
/// signs in, and shows the browser a page
/// saying so. Listens on 127.0.0.1 only.
final class Loopback: Sendable {
  private let listener: NWListener
  private let answers: AsyncStream<URL>
  private let feed: AsyncStream<URL>
    .Continuation

  init(port: UInt16 = SignIn.port) throws {
    let parameters = NWParameters.tcp
    parameters.allowLocalEndpointReuse = true
    parameters.requiredLocalEndpoint =
      .hostPort(
        host: .ipv4(.loopback),
        port: NWEndpoint.Port(
          integerLiteral: port
        )
      )
    listener = try NWListener(
      using: parameters
    )
    (answers, feed) = AsyncStream
      .makeStream()
  }

  /// Starts listening; returns once it is.
  func start() async throws {
    let (ready, report) =
      AsyncThrowingStream<Void, any Error>
        .makeStream()
    listener.stateUpdateHandler = { state in
      guard let end = Self.end(of: state)
      else {
        return
      }
      report.finish(throwing: end)
    }
    let sink = feed
    listener.newConnectionHandler = {
      Self.serve($0, feed: sink)
    }
    listener.start(queue: .global())
    var states = ready.makeAsyncIterator()
    _ = try await states.next()
  }

  /// How `state` ends starting: `nil`
  /// while it's still starting, else the
  /// error it failed with, if any.
  static func end(
    of state: NWListener.State
  ) -> NWError?? {
    switch state {
    case .ready:
      .some(nil)
    case .failed(let error),
      .waiting(let error):
      error
    default:
      nil
    }
  }

  /// The answer: the first visit to the
  /// callback page. Stops listening once
  /// it comes, or if cancelled.
  func callback() async throws -> URL {
    defer { listener.cancel() }
    return try await
      withTaskCancellationHandler {
        var visits = answers
          .makeAsyncIterator()
        guard let url = await visits.next()
        else {
          throw CancellationError()
        }
        return url
      } onCancel: {
        feed.finish()
      }
  }

  /// Answers one browser request: the
  /// callback page, or not found.
  private static func serve(
    _ connection: NWConnection,
    feed: AsyncStream<URL>.Continuation
  ) {
    connection.start(queue: .global())
    connection.receive(
      minimumIncompleteLength: 1,
      maximumLength: 65_536
    ) { data, _, _, _ in
      let url = data.flatMap(callback(in:))
      connection.send(
        content: reply(found: url != nil),
        completion: .contentProcessed { _ in
          connection.cancel()
        }
      )
      if let url {
        feed.yield(url)
      }
    }
  }

  /// The callback address `request` asks
  /// for, if it asks for that.
  static func callback(
    in request: Data
  ) -> URL? {
    let text = String(
      bytes: request, encoding: .utf8
    )
    let parts = text?.split(separator: " ")
    guard let parts, parts.count > 1,
      let url = URL(
        string: SignIn.home + parts[1]
      ),
      url.path() == SignIn.path
    else {
      return nil
    }
    return url
  }

  /// The browser's answer: a page saying
  /// it's done, or not found.
  static func reply(found: Bool) -> Data {
    let words = found ? String(localized: """
      You’re signed in. Close this page to \
      go back to One Very Last Story.
      """) : ""
    let page = found ? """
      <!doctype html><meta charset="utf-8">\
      <meta name="viewport" \
      content="width=device-width">\
      <p style="font: -apple-system-body">\
      \(words)</p>
      """ : ""
    let body = Data(page.utf8)
    let status = found
      ? "200 OK" : "404 Not Found"
    let head = [
      "HTTP/1.1 \(status)",
      "Content-Type: text/html; "
        + "charset=utf-8",
      "Content-Length: \(body.count)",
      "Connection: close",
      "",
      "",
    ]
    let text = head.joined(separator: "\r\n")
    return Data(text.utf8) + body
  }
}
