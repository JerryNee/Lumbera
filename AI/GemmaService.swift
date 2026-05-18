import Foundation

struct GemmaChatMessage: Sendable {
    let role: String
    let content: String
}

enum GemmaChatResult: @unchecked Sendable {
    case text(String)
    case functionCall(name: String, args: [String: Any])
}

@MainActor
final class GemmaService {
    static let shared = GemmaService()

    enum ProviderType: String, CaseIterable, Sendable {
        case ollama = "Ollama (Local)"
        case googleAI = "Google AI Studio"
    }

    var providerType: ProviderType = .googleAI
    var ollamaURL = "http://localhost:11434"
    var model = "gemma4"
    var googleModel = "gemma-4-31b-it"

    private static let apiKeyKey = "gemma_api_key"

    var googleAPIKey: String {
        get { UserDefaults.standard.string(forKey: Self.apiKeyKey) ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: Self.apiKeyKey) }
    }

    var isConfigured: Bool {
        switch providerType {
        case .ollama: return true
        case .googleAI: return !googleAPIKey.isEmpty
        }
    }

    func chat(messages: [GemmaChatMessage]) async throws -> String {
        var lastError: Error?
        for attempt in 0..<3 {
            do {
                switch providerType {
                case .ollama:
                    return try await performOllamaChat(
                        baseURL: ollamaURL, model: model, messages: messages
                    )
                case .googleAI:
                    return try await performGoogleChat(
                        apiKey: googleAPIKey, model: googleModel, messages: messages
                    )
                }
            } catch {
                lastError = error
                let isServerError = (error as NSError).code >= 500
                if isServerError && attempt < 2 {
                    try? await Task.sleep(for: .seconds(Double(attempt + 1)))
                    continue
                }
                throw error
            }
        }
        throw lastError ?? URLError(.unknown)
    }

    func chatWithVision(
        systemPrompt: String, userPrompt: String, imageData: Data
    ) async throws -> String {
        switch providerType {
        case .ollama:
            return try await performOllamaVisionChat(
                baseURL: ollamaURL, model: model,
                systemPrompt: systemPrompt, userPrompt: userPrompt, imageData: imageData
            )
        case .googleAI:
            return try await performGoogleVisionChat(
                apiKey: googleAPIKey, model: googleModel,
                systemPrompt: systemPrompt, userPrompt: userPrompt, imageData: imageData
            )
        }
    }

    func chatWithTools(
        messages: [GemmaChatMessage],
        tools: [[String: Any]]
    ) async throws -> GemmaChatResult {
        switch providerType {
        case .ollama:
            return try await performOllamaChatWithTools(
                baseURL: ollamaURL, model: model,
                messages: messages, tools: tools
            )
        case .googleAI:
            return try await performGoogleChatWithTools(
                apiKey: googleAPIKey, model: googleModel,
                messages: messages, tools: tools
            )
        }
    }

    func chatContinueAfterFunction(
        messages: [GemmaChatMessage],
        tools: [[String: Any]],
        functionName: String,
        functionArgs: [String: Any],
        functionResult: [String: Any]
    ) async throws -> String {
        switch providerType {
        case .ollama:
            return try await performOllamaContinueFunction(
                baseURL: ollamaURL, model: model,
                messages: messages, tools: tools,
                functionName: functionName, functionArgs: functionArgs,
                functionResult: functionResult
            )
        case .googleAI:
            return try await performGoogleContinueFunction(
                apiKey: googleAPIKey, model: googleModel,
                messages: messages, tools: tools,
                functionName: functionName, functionArgs: functionArgs,
                functionResult: functionResult
            )
        }
    }
}

// MARK: - Ollama

@MainActor private func performOllamaChat(
    baseURL: String, model: String, messages: [GemmaChatMessage]
) async throws -> String {
    guard let url = URL(string: "\(baseURL)/api/chat") else {
        throw URLError(.badURL)
    }
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.timeoutInterval = 120

    let body: [String: Any] = [
        "model": model,
        "messages": messages.map { ["role": $0.role, "content": $0.content] },
        "stream": false
    ]
    request.httpBody = try JSONSerialization.data(withJSONObject: body)

    let (data, _) = try await URLSession.shared.data(for: request)
    guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let message = json["message"] as? [String: Any],
          let content = message["content"] as? String else {
        throw URLError(.cannotParseResponse)
    }
    return content
}

// MARK: - Ollama (Vision)

@MainActor private func performOllamaVisionChat(
    baseURL: String, model: String,
    systemPrompt: String, userPrompt: String, imageData: Data
) async throws -> String {
    guard let url = URL(string: "\(baseURL)/api/chat") else {
        throw URLError(.badURL)
    }
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.timeoutInterval = 180

    let base64 = imageData.base64EncodedString()
    let body: [String: Any] = [
        "model": model,
        "messages": [
            ["role": "system", "content": systemPrompt],
            ["role": "user", "content": userPrompt, "images": [base64]]
        ],
        "stream": false
    ]
    request.httpBody = try JSONSerialization.data(withJSONObject: body)

    let (data, _) = try await URLSession.shared.data(for: request)
    guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let message = json["message"] as? [String: Any],
          let content = message["content"] as? String else {
        throw URLError(.cannotParseResponse)
    }
    return content
}

// MARK: - Ollama (Function Calling)

@MainActor private func performOllamaChatWithTools(
    baseURL: String, model: String,
    messages: [GemmaChatMessage], tools: [[String: Any]]
) async throws -> GemmaChatResult {
    guard let url = URL(string: "\(baseURL)/api/chat") else {
        throw URLError(.badURL)
    }
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.timeoutInterval = 180

    let ollamaTools: [[String: Any]] = tools.map { decl in
        [
            "type": "function",
            "function": decl
        ]
    }

    let body: [String: Any] = [
        "model": model,
        "messages": messages.map { ["role": $0.role, "content": $0.content] },
        "tools": ollamaTools,
        "stream": false
    ]
    request.httpBody = try JSONSerialization.data(withJSONObject: body)

    let (data, _) = try await URLSession.shared.data(for: request)
    guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let message = json["message"] as? [String: Any] else {
        throw URLError(.cannotParseResponse)
    }

    if let toolCalls = message["tool_calls"] as? [[String: Any]],
       let firstCall = toolCalls.first,
       let function = firstCall["function"] as? [String: Any],
       let name = function["name"] as? String {
        let args = function["arguments"] as? [String: Any] ?? [:]
        return .functionCall(name: name, args: args)
    }

    if let content = message["content"] as? String, !content.isEmpty {
        return .text(content)
    }

    throw URLError(.cannotParseResponse)
}

@MainActor private func performOllamaContinueFunction(
    baseURL: String, model: String,
    messages: [GemmaChatMessage], tools: [[String: Any]],
    functionName: String, functionArgs: [String: Any],
    functionResult: [String: Any]
) async throws -> String {
    guard let url = URL(string: "\(baseURL)/api/chat") else {
        throw URLError(.badURL)
    }
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.timeoutInterval = 180

    var ollamaMessages: [[String: Any]] = messages.map {
        ["role": $0.role, "content": $0.content]
    }

    let resultJSON = (try? JSONSerialization.data(withJSONObject: functionResult))
        .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"

    ollamaMessages.append([
        "role": "assistant",
        "content": "",
        "tool_calls": [[
            "function": [
                "name": functionName,
                "arguments": functionArgs
            ]
        ]]
    ])

    ollamaMessages.append([
        "role": "tool",
        "content": resultJSON
    ])

    let ollamaTools: [[String: Any]] = tools.map { decl in
        ["type": "function", "function": decl]
    }

    let body: [String: Any] = [
        "model": model,
        "messages": ollamaMessages,
        "tools": ollamaTools,
        "stream": false
    ]
    request.httpBody = try JSONSerialization.data(withJSONObject: body)

    let (data, _) = try await URLSession.shared.data(for: request)
    guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let message = json["message"] as? [String: Any],
          let content = message["content"] as? String else {
        throw URLError(.cannotParseResponse)
    }
    return content
}

// MARK: - Google AI (Text)

@MainActor private func performGoogleChat(
    apiKey: String, model: String, messages: [GemmaChatMessage]
) async throws -> String {
    let endpoint = "https://generativelanguage.googleapis.com/v1beta/models/"
        + "\(model):generateContent?key=\(apiKey)"
    guard let url = URL(string: endpoint) else {
        throw URLError(.badURL)
    }
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.timeoutInterval = 120

    var contents: [[String: Any]] = []
    var systemText: String?

    for msg in messages {
        if msg.role == "system" {
            systemText = msg.content
        } else {
            contents.append([
                "role": msg.role == "assistant" ? "model" : "user",
                "parts": [["text": msg.content]]
            ])
        }
    }

    var body: [String: Any] = ["contents": contents]
    if let sys = systemText {
        body["systemInstruction"] = ["parts": [["text": sys]]]
    }

    request.httpBody = try JSONSerialization.data(withJSONObject: body)

    let (data, response) = try await URLSession.shared.data(for: request)

    if let http = response as? HTTPURLResponse, http.statusCode != 200 {
        let errorBody = String(data: data, encoding: .utf8) ?? "unknown"
        throw NSError(
            domain: "GemmaAPI",
            code: http.statusCode,
            userInfo: [NSLocalizedDescriptionKey: "API error \(http.statusCode): \(errorBody)"]
        )
    }

    guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let candidates = json["candidates"] as? [[String: Any]],
          let content = candidates.first?["content"] as? [String: Any],
          let parts = content["parts"] as? [[String: Any]] else {
        throw URLError(.cannotParseResponse)
    }

    let responseParts = parts.filter { ($0["thought"] as? Bool) != true }
    guard let text = responseParts.last?["text"] as? String else {
        throw URLError(.cannotParseResponse)
    }
    return text
}

// MARK: - Google AI (Vision)

@MainActor private func performGoogleVisionChat(
    apiKey: String, model: String,
    systemPrompt: String, userPrompt: String, imageData: Data
) async throws -> String {
    let endpoint = "https://generativelanguage.googleapis.com/v1beta/models/"
        + "\(model):generateContent?key=\(apiKey)"
    guard let url = URL(string: endpoint) else { throw URLError(.badURL) }

    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.timeoutInterval = 120

    let base64 = imageData.base64EncodedString()
    let body: [String: Any] = [
        "contents": [[
            "role": "user",
            "parts": [
                ["text": userPrompt],
                ["inlineData": ["mimeType": "image/jpeg", "data": base64]]
            ]
        ]],
        "systemInstruction": ["parts": [["text": systemPrompt]]]
    ]

    request.httpBody = try JSONSerialization.data(withJSONObject: body)

    let (data, response) = try await URLSession.shared.data(for: request)

    if let http = response as? HTTPURLResponse, http.statusCode != 200 {
        let errorBody = String(data: data, encoding: .utf8) ?? "unknown"
        throw NSError(domain: "GemmaAPI", code: http.statusCode,
                      userInfo: [NSLocalizedDescriptionKey: "API error \(http.statusCode): \(errorBody)"])
    }

    guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let candidates = json["candidates"] as? [[String: Any]],
          let content = candidates.first?["content"] as? [String: Any],
          let parts = content["parts"] as? [[String: Any]] else {
        throw URLError(.cannotParseResponse)
    }

    let responseParts = parts.filter { ($0["thought"] as? Bool) != true }
    guard let text = responseParts.last?["text"] as? String else {
        throw URLError(.cannotParseResponse)
    }
    return text
}

// MARK: - Google AI (Function Calling)

@MainActor private func performGoogleChatWithTools(
    apiKey: String, model: String,
    messages: [GemmaChatMessage], tools: [[String: Any]]
) async throws -> GemmaChatResult {
    let endpoint = "https://generativelanguage.googleapis.com/v1beta/models/"
        + "\(model):generateContent?key=\(apiKey)"
    guard let url = URL(string: endpoint) else { throw URLError(.badURL) }

    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.timeoutInterval = 120

    var contents: [[String: Any]] = []
    var systemText: String?

    for msg in messages {
        if msg.role == "system" {
            systemText = msg.content
        } else {
            contents.append([
                "role": msg.role == "assistant" ? "model" : "user",
                "parts": [["text": msg.content]]
            ])
        }
    }

    var body: [String: Any] = [
        "contents": contents,
        "tools": [["functionDeclarations": tools]],
        "toolConfig": ["functionCallingConfig": ["mode": "AUTO"]]
    ]
    if let sys = systemText {
        body["systemInstruction"] = ["parts": [["text": sys]]]
    }

    request.httpBody = try JSONSerialization.data(withJSONObject: body)

    let (data, response) = try await URLSession.shared.data(for: request)

    if let http = response as? HTTPURLResponse, http.statusCode != 200 {
        let errorBody = String(data: data, encoding: .utf8) ?? "unknown"
        throw NSError(domain: "GemmaAPI", code: http.statusCode,
                      userInfo: [NSLocalizedDescriptionKey: "API error \(http.statusCode): \(errorBody)"])
    }

    guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let candidates = json["candidates"] as? [[String: Any]],
          let content = candidates.first?["content"] as? [String: Any],
          let parts = content["parts"] as? [[String: Any]] else {
        let rawBody = String(data: data, encoding: .utf8) ?? "empty"
        print("[GemmaTools] Parse error. Raw: \(rawBody.prefix(500))")
        throw URLError(.cannotParseResponse)
    }

    for part in parts {
        if let fc = part["functionCall"] as? [String: Any],
           let name = fc["name"] as? String {
            let args = fc["args"] as? [String: Any] ?? [:]
            print("[GemmaTools] Function call: \(name)")
            return .functionCall(name: name, args: args)
        }
    }

    let responseParts = parts.filter { ($0["thought"] as? Bool) != true }
    if let text = responseParts.last?["text"] as? String {
        print("[GemmaTools] Text response (no tool called)")
        return .text(text)
    }

    print("[GemmaTools] No text or functionCall in parts: \(parts)")
    throw URLError(.cannotParseResponse)
}

@MainActor private func performGoogleContinueFunction(
    apiKey: String, model: String,
    messages: [GemmaChatMessage], tools: [[String: Any]],
    functionName: String, functionArgs: [String: Any],
    functionResult: [String: Any]
) async throws -> String {
    let endpoint = "https://generativelanguage.googleapis.com/v1beta/models/"
        + "\(model):generateContent?key=\(apiKey)"
    guard let url = URL(string: endpoint) else { throw URLError(.badURL) }

    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.timeoutInterval = 120

    var contents: [[String: Any]] = []
    var systemText: String?

    for msg in messages {
        if msg.role == "system" {
            systemText = msg.content
        } else {
            contents.append([
                "role": msg.role == "assistant" ? "model" : "user",
                "parts": [["text": msg.content]]
            ])
        }
    }

    contents.append([
        "role": "model",
        "parts": [["functionCall": ["name": functionName, "args": functionArgs]]]
    ])

    contents.append([
        "role": "user",
        "parts": [["functionResponse": [
            "name": functionName,
            "response": functionResult
        ]]]
    ])

    var body: [String: Any] = [
        "contents": contents,
        "tools": [["functionDeclarations": tools]]
    ]
    if let sys = systemText {
        body["systemInstruction"] = ["parts": [["text": sys]]]
    }

    request.httpBody = try JSONSerialization.data(withJSONObject: body)

    let (data, response) = try await URLSession.shared.data(for: request)

    if let http = response as? HTTPURLResponse, http.statusCode != 200 {
        let errorBody = String(data: data, encoding: .utf8) ?? "unknown"
        throw NSError(domain: "GemmaAPI", code: http.statusCode,
                      userInfo: [NSLocalizedDescriptionKey: "API error \(http.statusCode): \(errorBody)"])
    }

    guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let candidates = json["candidates"] as? [[String: Any]],
          let content = candidates.first?["content"] as? [String: Any],
          let parts = content["parts"] as? [[String: Any]] else {
        throw URLError(.cannotParseResponse)
    }

    let responseParts = parts.filter { ($0["thought"] as? Bool) != true }
    guard let text = responseParts.last?["text"] as? String else {
        throw URLError(.cannotParseResponse)
    }
    return text
}
