import Foundation

enum GeminiClientError: Error {
    case notConfigured
    case invalidResponse
    case requestFailed(statusCode: Int, message: String)
}

/// Calls TaskFlow's own proxy (see gemini-proxy/), which holds the real
/// Gemini API key server-side. The app never talks to Google directly and
/// never carries the Gemini key — only a low-value shared secret that just
/// gates this proxy.
enum GeminiClient {
    private static func infoValue(_ key: String) -> String? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String,
              !value.isEmpty,
              !value.hasPrefix("$("),
              !value.hasPrefix("your-") else {
            return nil
        }
        return value
    }

    private static var proxyURL: URL? {
        infoValue("GeminiProxyURL").flatMap(URL.init(string:))
    }

    /// Sibling of the chat endpoint — .../api/chat -> .../api/classify.
    /// No separate config needed since it always lives next to proxyURL.
    private static var classifyURL: URL? {
        proxyURL?.deletingLastPathComponent().appendingPathComponent("classify")
    }

    private static var proxySecret: String? { infoValue("GeminiProxySecret") }

    static var isConfigured: Bool { proxyURL != nil }

    static func generateText(prompt: String, context: String? = nil) async throws -> String {
        guard let proxyURL else { throw GeminiClientError.notConfigured }
        let response: ChatResponse = try await post(url: proxyURL, body: ChatRequest(prompt: prompt, context: context))
        return response.text
    }

    /// Asks AI to label the message with one of the app's fixed intents —
    /// nothing else. Used only as a fallback when the local rule-based
    /// matcher can't classify a message at all; the app's existing Swift
    /// handlers still do all data extraction and execution, exactly as for
    /// a locally-matched intent. Returns "unknown" if classification fails
    /// or the model's answer doesn't match a known label.
    static func classifyIntent(_ text: String) async throws -> String {
        guard let classifyURL else { throw GeminiClientError.notConfigured }
        let response: ClassifyResponse = try await post(url: classifyURL, body: ClassifyRequest(prompt: text))
        return response.intent
    }

    private static func post<Body: Encodable, Response: Decodable>(url: URL, body: Body) async throws -> Response {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let proxySecret {
            request.setValue(proxySecret, forHTTPHeaderField: "X-App-Secret")
        }
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw GeminiClientError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let message = String(data: data, encoding: .utf8) ?? "unknown error"
            throw GeminiClientError.requestFailed(statusCode: http.statusCode, message: message)
        }
        return try JSONDecoder().decode(Response.self, from: data)
    }
}

private struct ChatRequest: Encodable {
    let prompt: String
    let context: String?
}

private struct ChatResponse: Decodable {
    let text: String
}

private struct ClassifyRequest: Encodable {
    let prompt: String
}

private struct ClassifyResponse: Decodable {
    let intent: String
}
