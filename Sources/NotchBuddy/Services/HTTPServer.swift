import Foundation
import Network

/// Minimal HTTP/1.1 server on 127.0.0.1 that accepts hook events from `notify.sh`.
///
/// Accepted request shapes (all `POST /event`):
///   1. JSON body — preferred, full session metadata:
///      `{"event":"working","session_id":"...","cwd":"...","terminal_program":"...","terminal_session_id":"...","tty":"..."}`
///   2. Plain-text body — just the event name (mapped to the `"default"` session).
///   3. Query string — `/event?event=working&session_id=…`.
///
/// `GET /health` returns "ok".
final class HTTPServer: @unchecked Sendable {
    typealias EventHandler = @Sendable (HookEvent) -> Void

    private let queue = DispatchQueue(label: "NotchBuddy.HTTPServer")
    private var listener: NWListener?
    private let handler: EventHandler

    init(handler: @escaping EventHandler) {
        self.handler = handler
    }

    func start(port: UInt16) throws {
        let params = NWParameters.tcp
        params.allowLocalEndpointReuse = true
        params.acceptLocalOnly = true

        guard let nwPort = NWEndpoint.Port(rawValue: port) else {
            throw NSError(domain: "HTTPServer", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "invalid port \(port)"])
        }
        let listener = try NWListener(using: params, on: nwPort)
        self.listener = listener

        listener.stateUpdateHandler = { state in
            if case .failed(let error) = state {
                Logger.error("listener failed: \(error)")
            }
        }
        listener.newConnectionHandler = { [weak self] conn in
            self?.handle(connection: conn)
        }
        listener.start(queue: queue)
    }

    private func handle(connection: NWConnection) {
        connection.start(queue: queue)
        receive(connection: connection, buffer: Data())
    }

    private func receive(connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            var buf = buffer
            if let data, !data.isEmpty { buf.append(data) }

            if let parsed = self.tryParse(buffer: buf) {
                self.respond(connection: connection, request: parsed)
            } else if error == nil && !isComplete {
                self.receive(connection: connection, buffer: buf)
            } else {
                connection.cancel()
            }
        }
    }

    private struct ParsedRequest {
        let method: String
        let path: String
        let body: Data
    }

    private func tryParse(buffer: Data) -> ParsedRequest? {
        let sep: [UInt8] = [0x0D, 0x0A, 0x0D, 0x0A]
        guard let headerEndRange = buffer.range(of: Data(sep)) else { return nil }
        let headerData = buffer.subdata(in: 0..<headerEndRange.lowerBound)
        guard let headerString = String(data: headerData, encoding: .utf8) else { return nil }

        let lines = headerString.components(separatedBy: "\r\n")
        guard let requestLine = lines.first else { return nil }
        let parts = requestLine.split(separator: " ").map(String.init)
        guard parts.count >= 2 else { return nil }
        let method = parts[0]
        let path = parts[1]

        var contentLength = 0
        for line in lines.dropFirst() where line.lowercased().hasPrefix("content-length:") {
            let value = line.dropFirst("content-length:".count).trimmingCharacters(in: .whitespaces)
            contentLength = Int(value) ?? 0
        }

        let bodyStart = headerEndRange.upperBound
        let available = buffer.count - bodyStart
        guard available >= contentLength else { return nil }
        let body = buffer.subdata(in: bodyStart..<(bodyStart + contentLength))
        return ParsedRequest(method: method, path: path, body: body)
    }

    private func respond(connection: NWConnection, request: ParsedRequest) {
        if request.method == "POST" && request.path.hasPrefix("/event") {
            if let event = parseEvent(body: request.body, path: request.path) {
                handler(event)
                send(connection: connection, status: 204, statusText: "No Content")
            } else {
                send(connection: connection, status: 400, statusText: "Bad Request", body: "missing event\n")
            }
        } else if request.method == "GET" && request.path == "/health" {
            send(connection: connection, status: 200, statusText: "OK", body: "ok\n")
        } else {
            send(connection: connection, status: 404, statusText: "Not Found")
        }
    }

    private func parseEvent(body: Data, path: String) -> HookEvent? {
        if let text = String(data: body, encoding: .utf8) {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.hasPrefix("{"),
               let data = trimmed.data(using: .utf8),
               let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                return jsonEvent(obj)
            }
            if !trimmed.isEmpty,
               let status = SessionStatus(notifyName: trimmed) {
                return HookEvent(status: status, sessionId: "default", cwd: nil, terminal: nil)
            }
        }
        if let q = URLComponents(string: "http://x" + path)?.queryItems {
            if let raw = q.first(where: { $0.name == "type" || $0.name == "event" })?.value,
               let status = SessionStatus(notifyName: raw) {
                return HookEvent(
                    status: status,
                    sessionId: q.first { $0.name == "session_id" }?.value ?? "default",
                    cwd: q.first { $0.name == "cwd" }?.value,
                    terminal: nil
                )
            }
        }
        return nil
    }

    private func jsonEvent(_ obj: [String: Any]) -> HookEvent? {
        guard let raw = obj["event"] as? String,
              let status = SessionStatus(notifyName: raw)
        else { return nil }

        let program = nonEmpty(obj["terminal_program"] as? String)
        let termSession = nonEmpty(obj["terminal_session_id"] as? String)
        let tty = nonEmpty(obj["tty"] as? String)
        let locator: TerminalLocator? = (program != nil || termSession != nil || tty != nil)
            ? TerminalLocator(program: program, sessionId: termSession, tty: tty)
            : nil

        return HookEvent(
            status: status,
            sessionId: nonEmpty(obj["session_id"] as? String) ?? "default",
            cwd: nonEmpty(obj["cwd"] as? String),
            terminal: locator
        )
    }

    private func nonEmpty(_ s: String?) -> String? {
        guard let s, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return s
    }

    private func send(connection: NWConnection, status: Int, statusText: String, body: String = "") {
        let bodyData = body.data(using: .utf8) ?? Data()
        var response = "HTTP/1.1 \(status) \(statusText)\r\n"
        response += "Content-Length: \(bodyData.count)\r\n"
        response += "Content-Type: text/plain; charset=utf-8\r\n"
        response += "Connection: close\r\n"
        response += "\r\n"
        var data = response.data(using: .utf8) ?? Data()
        data.append(bodyData)
        connection.send(content: data, completion: .contentProcessed { _ in
            connection.cancel()
        })
    }
}

private extension SessionStatus {
    /// Lenient parser for the values `notify.sh` is allowed to send.
    init?(notifyName: String) {
        switch notifyName.lowercased() {
        case "working":                                 self = .working
        case "needs-attention", "needsattention",
             "attention", "needs":                      self = .needsAttention
        case "done", "finished":                        self = .done
        case "idle":                                    self = .idle
        default:                                        return nil
        }
    }
}
