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

    private static var proxySecret: String? { infoValue("GeminiProxySecret") }

    static var isConfigured: Bool { proxyURL != nil }

    static func generateText(prompt: String, context: String? = nil) async throws -> String {
        guard let proxyURL else { throw GeminiClientError.notConfigured }

        var request = URLRequest(url: proxyURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let proxySecret {
            request.setValue(proxySecret, forHTTPHeaderField: "X-App-Secret")
        }
        request.httpBody = try JSONEncoder().encode(ChatRequest(prompt: prompt, context: context))

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw GeminiClientError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let message = String(data: data, encoding: .utf8) ?? "unknown error"
            throw GeminiClientError.requestFailed(statusCode: http.statusCode, message: message)
        }

        let decoded = try JSONDecoder().decode(ChatResponse.self, from: data)
        return decoded.text
    }
}

private struct ChatRequest: Encodable {
    let prompt: String
    let context: String?
}

private struct ChatResponse: Decodable {
    let text: String
}
