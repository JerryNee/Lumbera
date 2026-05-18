import SwiftUI

struct AIChatPanel: View {
    @ObservedObject var viewModel: AITutorViewModel
    @State private var inputText = ""
    @State private var apiKeyInput = ""
    @State private var showSettings = false
    @State private var selectedProvider: GemmaService.ProviderType = GemmaService.shared.providerType

    private var isConfigured: Bool {
        switch selectedProvider {
        case .ollama: return true
        case .googleAI: return !GemmaService.shared.googleAPIKey.isEmpty
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "brain.head.profile")
                        .font(.system(size: 16))
                        .foregroundColor(Color(hex: "A78BFA"))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("AI Clinical Tutor")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(DS.textPrimary)
                        Text("Powered by Gemma 4")
                            .font(.system(size: 10))
                            .foregroundColor(DS.textSecondary)
                    }
                }
                Spacer()

                if isConfigured {
                    Button(action: { showSettings.toggle() }) {
                        Image(systemName: "gearshape")
                            .font(.system(size: 16))
                            .foregroundColor(DS.textSecondary)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.trailing, 8)
                }

                Button(action: { viewModel.showChat = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(DS.textSecondary)
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(16)
            .background(Color.white.opacity(0.05))

            Rectangle().fill(DS.border).frame(height: 0.5)

            if showSettings {
                apiKeySettingsBar
                Rectangle().fill(DS.border).frame(height: 0.5)
            }

            if !isConfigured {
                apiKeySetupView
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            if viewModel.chatMessages.isEmpty {
                                emptyState
                            }

                            ForEach(viewModel.chatMessages) { msg in
                                chatBubble(msg)
                                    .id(msg.id)
                            }

                            if viewModel.isResponding {
                                HStack(spacing: 8) {
                                    ProgressView()
                                        .scaleEffect(0.6)
                                        .tint(Color(hex: "A78BFA"))
                                    Text("Thinking...")
                                        .font(.system(size: 12))
                                        .foregroundColor(DS.textSecondary)
                                    Spacer()
                                }
                                .padding(.horizontal, 16)
                            }
                        }
                        .padding(16)
                    }
                    .onChange(of: viewModel.chatMessages.count) { _ in
                        if let lastId = viewModel.chatMessages.last?.id {
                            withAnimation { proxy.scrollTo(lastId, anchor: .bottom) }
                        }
                    }
                }

                Rectangle().fill(DS.border).frame(height: 0.5)

                HStack(spacing: 10) {
                    TextField("Ask about the procedure...", text: $inputText)
                        .font(.system(size: 13))
                        .foregroundColor(DS.textPrimary)
                        .tint(Color(hex: "A78BFA"))
                        .onSubmit { sendMessage() }
                        .textFieldStyle(.plain)

                    Button(action: sendMessage) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(
                                inputText.trimmingCharacters(in: .whitespaces).isEmpty
                                    ? DS.textSecondary.opacity(0.3)
                                    : Color(hex: "A78BFA")
                            )
                    }
                    .buttonStyle(PlainButtonStyle())
                    .disabled(
                        inputText.trimmingCharacters(in: .whitespaces).isEmpty
                        || viewModel.isResponding
                    )
                }
                .padding(12)
                .background(Color.white.opacity(0.05))
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, .dark)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(hex: "A78BFA").opacity(0.2), lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .onChange(of: selectedProvider) { newValue in
            GemmaService.shared.providerType = newValue
        }
    }

    private var apiKeySetupView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "key.fill")
                .font(.system(size: 36))
                .foregroundColor(Color(hex: "A78BFA").opacity(0.4))

            Text("Connect to Gemma")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(DS.textPrimary)

            Text("Enter your Google AI Studio API key\nto enable the AI Clinical Tutor.")
                .font(.system(size: 12))
                .foregroundColor(DS.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(2)

            VStack(spacing: 10) {
                TextField("Paste API key here", text: $apiKeyInput)
                    .font(.system(size: 13))
                    .foregroundColor(DS.textPrimary)
                    .tint(Color(hex: "A78BFA"))
                    .textFieldStyle(.plain)
                    .padding(10)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color(hex: "A78BFA").opacity(0.3), lineWidth: 0.5)
                    )

                Button(action: {
                    let key = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !key.isEmpty else { return }
                    GemmaService.shared.googleAPIKey = key
                    apiKeyInput = ""
                }) {
                    Text("Save & Connect")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color(hex: "A78BFA"))
                        .cornerRadius(8)
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 20)

            Spacer()
        }
        .padding(20)
    }

    @State private var ollamaURLInput = GemmaService.shared.ollamaURL

    private var apiKeySettingsBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "server.rack")
                    .font(.system(size: 10))
                    .foregroundColor(Color(hex: "A78BFA"))
                Text("Provider")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(DS.textSecondary)
                Spacer()
                Picker("", selection: $selectedProvider) {
                    ForEach(GemmaService.ProviderType.allCases, id: \.self) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 220)
            }

            if selectedProvider == .ollama {
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "network")
                            .font(.system(size: 10))
                            .foregroundColor(Color(hex: "30D158"))
                        Text("Ollama Server URL")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(DS.textSecondary)
                        Spacer()
                    }
                    HStack(spacing: 8) {
                        TextField("http://192.168.1.100:11434", text: $ollamaURLInput)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(DS.textPrimary)
                            .tint(Color(hex: "30D158"))
                            .textFieldStyle(.plain)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .padding(8)
                            .background(Color.white.opacity(0.08))
                            .cornerRadius(6)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color(hex: "30D158").opacity(0.3), lineWidth: 0.5)
                            )
                        Button(action: {
                            GemmaService.shared.ollamaURL = ollamaURLInput
                                .trimmingCharacters(in: .whitespacesAndNewlines)
                        }) {
                            Text("Save")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color(hex: "30D158"))
                                .cornerRadius(6)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    Text("Run `ollama serve` on your Mac, then enter its IP address")
                        .font(.system(size: 9))
                        .foregroundColor(DS.textSecondary.opacity(0.6))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "key.fill")
                        .font(.system(size: 10))
                        .foregroundColor(Color(hex: "A78BFA"))
                    Text("API Key: ••••\(String(GemmaService.shared.googleAPIKey.suffix(4)))")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(DS.textSecondary)
                    Spacer()
                    Button(action: {
                        GemmaService.shared.googleAPIKey = ""
                        showSettings = false
                    }) {
                        Text("Remove")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(Color(hex: "FF453A"))
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.03))
        .animation(.easeInOut(duration: 0.2), value: selectedProvider)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "bubble.left.and.text.bubble.right")
                .font(.system(size: 32))
                .foregroundColor(Color(hex: "A78BFA").opacity(0.3))
            Text("Ask me anything about\nlumbar puncture technique")
                .font(.system(size: 13))
                .foregroundColor(DS.textSecondary)
                .multilineTextAlignment(.center)

            VStack(spacing: 6) {
                quickPrompt("Why do we target L3/L4?")
                quickPrompt("How to improve stability?")
                quickPrompt("What causes a traumatic tap?")
            }
        }
        .padding(.top, 40)
    }

    private func quickPrompt(_ text: String) -> some View {
        Button(action: {
            inputText = text
            sendMessage()
        }) {
            Text(text)
                .font(.system(size: 11))
                .foregroundColor(Color(hex: "A78BFA"))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color(hex: "A78BFA").opacity(0.1))
                .cornerRadius(12)
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func chatBubble(_ msg: ChatBubble) -> some View {
        let isUser = msg.role == "user"
        return HStack {
            if isUser { Spacer(minLength: 40) }
            Text(msg.content)
                .font(.system(size: 12))
                .foregroundColor(isUser ? .white : DS.textPrimary.opacity(0.9))
                .lineSpacing(2)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    isUser
                        ? Color(hex: "A78BFA").opacity(0.3)
                        : Color.white.opacity(0.08)
                )
                .cornerRadius(12)
            if !isUser { Spacer(minLength: 40) }
        }
    }

    private func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        inputText = ""
        viewModel.sendMessage(text)
    }
}
