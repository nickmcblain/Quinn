// SPDX-License-Identifier: Apache-2.0 OR MIT

import SwiftUI
import UIKit

struct HomeView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @State private var log: ConversationLog
    @State private var draft: String
    @State private var sidebarOpen: Bool
    @State private var seeded: Bool
    @State private var listening = false
    @State private var applyingSpeech = false
    @State private var askedBySpeak = false
    @State private var attachedPhoto: Data?
    @State private var showCamera = false
    @State private var showLibrary = false
    @State private var showPhotoChoices = false
    @State private var notice: String?
    @State private var asking = false
    @State private var thinkingConversationId: UUID?
    @State private var loaded = false
    @State private var showSettings: Bool
    @State private var demoStarted = false
    @State private var speakingLineId: UUID?
    @State private var dictation = SpeechDictation()
    @State private var reader = ReadAloud()
    @AppStorage(themeStorageKey) private var themeRaw = AppTheme.system.rawValue
    @AppStorage(textSizeStorageKey) private var textSizeRaw = TextSizeChoice.standard.rawValue
    @AppStorage(uiStyleStorageKey) private var uiStyleRaw = QuinnStyle.fallback.rawValue

    init() {
        let seededNow = launchFlag("-SeedHistory")
        _seeded = State(initialValue: seededNow)
        _log = State(initialValue: seededNow ? seededLog(now: Date()) : ConversationLog())
        _draft = State(initialValue: launchValue("-Draft") ?? "")
        _sidebarOpen = State(initialValue: launchFlag("-OpenSidebar"))
        _showSettings = State(initialValue: launchFlag("-OpenSettings") || launchFlag("-DemoTheme"))
    }

    private var appearance: AppTheme {
        AppTheme(rawValue: themeRaw) ?? .system
    }

    private var textSize: TextSizeChoice {
        TextSizeChoice(rawValue: textSizeRaw) ?? .standard
    }

    private var uiStyle: QuinnStyle {
        QuinnStyle.resolved(uiStyleRaw)
    }

    var body: some View {
        let look = QuinnTheme.make(style: uiStyle, scheme: scheme)
        ZStack {
            HomeScreen(
                look: look,
                messages: activeConversation(in: log)?.messages ?? [],
                draft: $draft,
                attachedPhoto: attachedPhoto,
                listening: listening,
                asking: asking,
                thinking: thinkingConversationId != nil && thinkingConversationId == log.activeId,
                speakingLineId: speakingLineId,
                reduceMotion: reduceMotion,
                reduceTransparency: reduceTransparency,
                onMenu: { sidebarOpen = true },
                onCamera: openCamera,
                onSpeak: toggleSpeak,
                onRemovePhoto: { attachedPhoto = nil },
                onListen: toggleListen,
                onSend: sendDraft
            )
            .accessibilityHidden(sidebarOpen)
            .allowsHitTesting(!sidebarOpen)

            if sidebarOpen {
                Sidebar(
                    look: look,
                    conversations: newestFirst(log.conversations),
                    reduceTransparency: reduceTransparency,
                    onClose: { sidebarOpen = false },
                    onNew: {
                        stopVoice()
                        log = startFresh(log)
                        draft = ""
                        attachedPhoto = nil
                        askedBySpeak = false
                        save()
                        sidebarOpen = false
                    },
                    onOpen: { id in
                        stopVoice()
                        log = openConversation(id, log: log, now: Date())
                        save()
                        sidebarOpen = false
                    },
                    onSettings: { showSettings = true }
                )
                .transition(reduceMotion ? .identity : .move(edge: .leading))
                .zIndex(1)
            }
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.36), value: sidebarOpen)
        .preferredColorScheme(appearance.scheme)
        .tint(look.ink)
        .dynamicTypeSize(textSize.dynamicType)
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .onAppear {
            wireVoice()
            loadIfNeeded()
            startThemeDemo()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                stopVoice()
            }
            guard phase == .active, loaded else {
                return
            }
            let retired = retireIfIdle(log, now: Date(), idle: conversationIdleSeconds)
            if retired != log {
                log = retired
                save()
            }
        }
        .onChange(of: draft) { _, _ in
            if applyingSpeech {
                return
            }
            if listening {
                stopListening(keepText: true)
            } else {
                askedBySpeak = false
            }
        }
        .task {
            guard launchFlag("-DemoDrawer"), !sidebarOpen else {
                return
            }
            try? await Task.sleep(for: .milliseconds(650))
            sidebarOpen = true
            try? await Task.sleep(for: .milliseconds(1400))
            sidebarOpen = false
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraCapture { image in
                attach(image)
            }
        }
        .fullScreenCover(isPresented: $showLibrary) {
            PhotoLibraryPicker { image in
                attach(image)
            }
        }
        .confirmationDialog("Show a photo", isPresented: $showPhotoChoices, titleVisibility: .visible) {
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                Button("Take Photo") { showCamera = true }
            }
            Button("Choose Photo") { showLibrary = true }
            Button("Cancel", role: .cancel) {}
        }
        .alert(notice ?? "", isPresented: noticePresented) {
            Button("OK", role: .cancel) {}
        }
    }

    private var noticePresented: Binding<Bool> {
        Binding(
            get: { notice != nil },
            set: { show in
                if !show {
                    notice = nil
                }
            }
        )
    }

    private func wireVoice() {
        dictation.onPartial = { text in
            applyingSpeech = true
            draft = text
            applyingSpeech = false
        }
        dictation.onFinished = { text in
            applyingSpeech = true
            draft = text
            applyingSpeech = false
            listening = false
        }
        dictation.onFailed = { message in
            listening = false
            notice = message
        }
        reader.onChange = {
            speakingLineId = reader.speakingLineId
        }
    }

    private func startThemeDemo() {
        guard launchFlag("-DemoTheme"), !demoStarted else {
            return
        }
        demoStarted = true
        Task { @MainActor in
            showSettings = true
            try? await Task.sleep(for: .milliseconds(600))
            themeRaw = AppTheme.light.rawValue
            try? await Task.sleep(for: .milliseconds(800))
            themeRaw = AppTheme.dark.rawValue
            try? await Task.sleep(for: .milliseconds(800))
            themeRaw = AppTheme.system.rawValue
        }
    }

    private func loadIfNeeded() {
        guard !loaded else {
            return
        }
        loaded = true
        guard !seeded else {
            return
        }
        log = retireIfIdle(
            loadConversationLog(from: conversationLogURL()),
            now: Date(),
            idle: conversationIdleSeconds
        )
        save()
    }

    private func save() {
        guard !seeded else {
            return
        }
        saveConversationLog(log, to: conversationLogURL())
    }

    private func commit(_ next: ConversationLog) {
        log = next
        save()
    }

    private func sendDraft() {
        guard !asking else {
            return
        }
        if listening {
            stopListening(keepText: true)
        }
        reader.stop()
        let photo = attachedPhoto
        let spoken = askedBySpeak
        let question = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        let history = historyTurns(in: log).map { QuinnHistoryTurn(role: $0.role, text: $0.text) }
        let next = sendQuestion(draft, photoJPEG: photo, log: log, now: Date())
        guard next != log, let conversationId = next.activeId else {
            return
        }
        draft = ""
        attachedPhoto = nil
        askedBySpeak = false
        listening = false
        asking = true
        thinkingConversationId = conversationId
        commit(next)
        Task { @MainActor in
            let outcome = await askQuinn(question: question, photoJPEG: photo, history: history)
            asking = false
            if thinkingConversationId == conversationId {
                thinkingConversationId = nil
            }
            let reply: String
            let readAloud: Bool
            switch outcome {
            case .answered(let answer):
                reply = answer
                readAloud = spoken
            case .failed(let message):
                reply = message
                readAloud = false
            }
            let updated = appendQuinnReply(reply, to: conversationId, log: log, now: Date())
            commit(updated)
            if readAloud, let line = updated.conversations.first(where: { $0.id == conversationId })?.messages.last {
                reader.speak(line.text, lineId: line.id)
            }
        }
    }

    private func openCamera() {
        stopVoice()
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            showPhotoChoices = true
        } else {
            showLibrary = true
        }
    }

    private func attach(_ image: UIImage?) {
        showCamera = false
        showLibrary = false
        guard let image else {
            return
        }
        guard let jpeg = preparedPhotoJPEG(from: image) else {
            notice = "Quinn couldn't use that photo. Please try another picture."
            return
        }
        attachedPhoto = jpeg
    }

    private func toggleSpeak() {
        if listening {
            stopListening(keepText: true)
            return
        }
        reader.stop()
        playTalkHaptic()
        Task { @MainActor in
            if let problem = await dictation.start() {
                listening = false
                notice = problem
                return
            }
            listening = true
            askedBySpeak = true
        }
    }

    private func stopListening(keepText: Bool) {
        dictation.stop()
        listening = false
        if !keepText {
            applyingSpeech = true
            draft = ""
            applyingSpeech = false
        }
    }

    private func toggleListen(_ line: ChatLine) {
        if speakingLineId == line.id {
            reader.stop()
            return
        }
        if listening {
            stopListening(keepText: true)
        }
        reader.speak(line.text, lineId: line.id)
    }

    private func stopVoice() {
        dictation.stop()
        reader.stop()
        listening = false
        speakingLineId = nil
    }

    private func playTalkHaptic() {
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.prepare()
        generator.impactOccurred(intensity: 1)
    }
}

struct HomeScreen: View {
    let look: QuinnTheme
    let messages: [ChatLine]
    @Binding var draft: String
    let attachedPhoto: Data?
    let listening: Bool
    let asking: Bool
    let thinking: Bool
    let speakingLineId: UUID?
    let reduceMotion: Bool
    let reduceTransparency: Bool
    let onMenu: () -> Void
    let onCamera: () -> Void
    let onSpeak: () -> Void
    let onRemovePhoto: () -> Void
    let onListen: (ChatLine) -> Void
    let onSend: () -> Void

    @ScaledMetric(relativeTo: .title) private var greetingScale: CGFloat = 1
    @ScaledMetric(relativeTo: .body) private var bodyScale: CGFloat = 1

    private var composerHeight: CGFloat {
        max(CGFloat(QuinnTokens.composerHeightPt), bodyScale * CGFloat(QuinnTokens.composerHeightPt))
    }
    private var hasText: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    private var canSend: Bool {
        !asking && (hasText || attachedPhoto != nil)
    }

    var body: some View {
        ZStack {
            look.background.ignoresSafeArea()
            VStack(spacing: 0) {
                if messages.isEmpty {
                    welcome
                } else {
                    transcript
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .bottom, spacing: 8) {
                composer
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .overlay(alignment: .topLeading) {
            GlassCircleButton(
                label: "Menu",
                look: look,
                reduceTransparency: reduceTransparency,
                action: onMenu
            ) {
                TwoLineMark()
            }
            .fixedSize()
            .padding(.leading, 16)
            .padding(.top, 0)
        }
    }

    private var welcome: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            Text(firstOpenGreeting)
                .font(look.greetingFont(scale: greetingScale))
                .foregroundStyle(look.greetingInk)
                .multilineTextAlignment(.center)
                .lineSpacing(6)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 28)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Color.clear.frame(height: 40)
        }
    }

    private var transcript: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    ForEach(messages) { line in
                        message(line)
                            .id(line.id)
                    }
                    if thinking {
                        thinkingRow
                            .id("thinking")
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 72)
                .padding(.bottom, 8)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: messages.count) { _, _ in
                scrollToLatest(proxy)
            }
            .onChange(of: thinking) { _, _ in
                scrollToLatest(proxy)
            }
            .onAppear {
                scrollToLatest(proxy)
            }
        }
    }

    private var thinkingRow: some View {
        replyChrome(
            Text("Thinking...")
                .font(look.bodyFont(scale: bodyScale, weight: .medium))
                .foregroundStyle(look.replyInk)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        )
        .accessibilityLabel("Thinking")
    }

    private func scrollToLatest(_ proxy: ScrollViewProxy) {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.25)) {
            if thinking {
                proxy.scrollTo("thinking", anchor: .bottom)
            } else if let id = messages.last?.id {
                proxy.scrollTo(id, anchor: .bottom)
            }
        }
    }

    private func message(_ line: ChatLine) -> some View {
        VStack(alignment: line.fromQuinn ? .leading : .trailing, spacing: 8) {
            if let jpeg = line.photoJPEG, let image = photoImage(from: jpeg) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 132, height: 132)
                    .clipShape(RoundedRectangle(cornerRadius: look.userBubbleRadius, style: .continuous))
                    .accessibilityLabel("Photo you sent")
            }
            if line.fromQuinn {
                quinnReply(line)
            } else {
                userBubble(line)
            }
        }
        .frame(maxWidth: .infinity, alignment: line.fromQuinn ? .leading : .trailing)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(line.fromQuinn ? "Quinn. \(line.text)" : "You. \(line.text)")
    }

    private func userBubble(_ line: ChatLine) -> some View {
        Text(line.text)
            .font(look.bodyFont(scale: bodyScale))
            .foregroundStyle(look.userBubbleInk)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .modifier(UserBubbleChrome(look: look, reduceTransparency: reduceTransparency))
            .frame(maxWidth: 320, alignment: .trailing)
    }

    private func quinnReply(_ line: ChatLine) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            replyChrome(
                Text(line.text)
                    .font(look.bodyFont(scale: bodyScale))
                    .foregroundStyle(look.replyInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
            )
            listenButton(for: line)
                .padding(.leading, look.replyAccent == nil ? 0 : look.replyAccentWidth + 12)
        }
        .frame(maxWidth: 340, alignment: .leading)
    }

    @ViewBuilder
    private func replyChrome<Content: View>(_ content: Content) -> some View {
        if let accent = look.replyAccent {
            content
                .padding(.leading, look.replyAccentWidth + 12)
                .overlay(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(accent)
                        .frame(width: look.replyAccentWidth)
                }
        } else if look.replyUsesCard {
            content
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .modifier(QuinnCardChrome(theme: look, reduceTransparency: reduceTransparency))
        } else {
            content
        }
    }

    private func listenButton(for line: ChatLine) -> some View {
        let speaking = speakingLineId == line.id
        return Button {
            onListen(line)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: speaking ? "stop.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 15, weight: .semibold))
                Text(speaking ? "Stop" : "Listen")
                    .font(look.controlFont(scale: bodyScale, weight: .semibold))
            }
            .foregroundStyle(look.ink)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .modifier(
                QuinnCapsuleChrome(
                    theme: look,
                    reduceTransparency: reduceTransparency,
                    fill: look.listenFill,
                    stroke: look.listenStroke,
                    strokeWidth: look.controlStrokeWidth
                )
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(speaking ? "Stop reading aloud" : "Listen to this reply")
    }

    private var composer: some View {
        Group {
            if look.usesGlass && !reduceTransparency {
                GlassEffectContainer(spacing: 8) {
                    composerStack
                }
            } else {
                composerStack
            }
        }
        .padding(.horizontal, CGFloat(QuinnTokens.marginPt))
        .padding(.bottom, look.chrome == .keycap ? 8 : 4)
    }

    private var composerStack: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                cameraChip
                speakChip
            }
            if let attachedPhoto, let image = photoImage(from: attachedPhoto) {
                photoPreview(image)
            }
            composerBar
                .modifier(
                    QuinnCapsuleChrome(
                        theme: look,
                        reduceTransparency: reduceTransparency,
                        fill: look.composerFill,
                        stroke: look.composerStroke,
                        strokeWidth: look.composerStrokeWidth
                    )
                )
        }
    }

    private func photoPreview(_ image: UIImage) -> some View {
        HStack(spacing: 12) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 72, height: 72)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityLabel("Photo to send")
            Spacer(minLength: 0)
            Button(action: onRemovePhoto) {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(look.ink)
                    .frame(width: 44, height: 44)
                    .modifier(QuinnCircleChrome(theme: look, reduceTransparency: reduceTransparency))
                    .frame(width: 72, height: 72)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove photo")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .modifier(
            QuinnCapsuleChrome(
                theme: look,
                reduceTransparency: reduceTransparency,
                fill: look.controlFill,
                stroke: look.controlStroke,
                strokeWidth: look.controlStrokeWidth
            )
        )
    }

    private var composerBar: some View {
        HStack(spacing: 8) {
            field
            sendButton
        }
        .padding(.leading, 26)
        .padding(.trailing, 10)
        .frame(maxWidth: .infinity)
        .frame(minHeight: composerHeight)
    }

    private var cameraChip: some View {
        Button(action: onCamera) {
            chipLabel(icon: "camera", title: "Camera")
                .modifier(
                    QuinnCapsuleChrome(
                        theme: look,
                        reduceTransparency: reduceTransparency,
                        fill: look.controlFill,
                        stroke: look.controlStroke,
                        strokeWidth: look.controlStrokeWidth
                    )
                )
        }
        .buttonStyle(.plain)
        .padding(.top, 16)
        .contentShape(Rectangle())
        .accessibilityLabel("Take a photo to check")
    }

    private var speakChip: some View {
        Button(action: onSpeak) {
            chipLabel(icon: listening ? "mic.fill" : "mic", title: listening ? "Stop" : "Speak")
                .modifier(
                    QuinnCapsuleChrome(
                        theme: look,
                        reduceTransparency: reduceTransparency,
                        fill: look.controlFill,
                        stroke: look.controlStroke,
                        strokeWidth: look.controlStrokeWidth
                    )
                )
        }
        .buttonStyle(.plain)
        .padding(.top, 16)
        .contentShape(Rectangle())
        .accessibilityLabel(listening ? "Stop listening" : "Speak your question")
        .accessibilityValue(listening ? "Listening" : "")
        .accessibilityHint(listening ? "Stops listening and keeps the words so you can edit them." : "Starts listening so you can speak your question.")
    }

    private func chipLabel(icon: String, title: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
            Text(title)
                .font(look.controlFont(scale: bodyScale, weight: .medium))
        }
        .foregroundStyle(look.ink)
        .frame(maxWidth: .infinity)
        .frame(minHeight: 56)
    }

    private var field: some View {
        TextField(
            "",
            text: $draft,
            prompt: Text(listening ? "Listening…" : "Ask Quinn").foregroundColor(look.placeholderInk)
        )
        .font(look.controlFont(scale: bodyScale, weight: look.bodyWeight))
        .foregroundStyle(look.ink)
        .tint(look.ink)
        .textFieldStyle(.plain)
        .submitLabel(.send)
        .lineLimit(1)
        .onSubmit(onSend)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityLabel(listening ? "Listening" : "Ask Quinn")
    }

    private var sendButton: some View {
        Button {
            if canSend {
                onSend()
            }
        } label: {
            Image(systemName: "arrow.up")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(canSend ? look.sendArrow : look.sendArrowDisabled)
                .frame(width: 52, height: 52)
                .background(canSend ? look.sendFill : look.sendFillDisabled, in: Circle())
                .padding(10)
                .contentShape(Rectangle())
                .padding(-10)
        }
        .buttonStyle(.plain)
        .fixedSize()
        .accessibilityLabel("Send")
        .accessibilityHint(canSend ? "Sends your question" : "Type a question or add a photo first")
    }
}

struct UserBubbleChrome: ViewModifier {
    var look: QuinnTheme
    var reduceTransparency: Bool

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: look.userBubbleRadius, style: .continuous)
        if look.usesGlass && !reduceTransparency {
            content.glassEffect(.regular, in: shape)
        } else {
            content
                .background(look.userBubbleFill, in: shape)
                .overlay {
                    shape.strokeBorder(look.userBubbleStroke, lineWidth: look.userBubbleStrokeWidth)
                }
        }
    }
}

struct Sidebar: View {
    let look: QuinnTheme
    let conversations: [Conversation]
    let reduceTransparency: Bool
    let onClose: () -> Void
    let onNew: () -> Void
    let onOpen: (UUID) -> Void
    let onSettings: () -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var titleScale: CGFloat = 1
    @ScaledMetric(relativeTo: .footnote) private var sectionScale: CGFloat = 1
    @ScaledMetric(relativeTo: .body) private var bodyScale: CGFloat = 1

    private var titleSize: CGFloat { titleScale * QuinnTokens.titlePt }
    private var sectionSize: CGFloat { sectionScale * QuinnTokens.sectionPt }
    private var rowPitch: CGFloat { max(look.bodyPointSize * bodyScale + 18, bodyScale * QuinnTokens.rowPitchPt) }

    var body: some View {
        ZStack {
            look.background.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 0) {
                Text("Quinn")
                    .font(.system(size: titleSize, weight: .medium, design: look.greetingDesign))
                    .foregroundStyle(look.ink)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(.leading, 22)
                    .padding(.trailing, 84)
                    .padding(.top, 6)
                    .accessibilityAddTraits(.isHeader)

                Text("Recent")
                    .font(.system(size: sectionSize, weight: .medium, design: look.controlDesign))
                    .foregroundStyle(look.mutedInk)
                    .padding(.leading, 22)
                    .padding(.top, 26)
                    .padding(.bottom, 6)
                    .accessibilityAddTraits(.isHeader)

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if conversations.isEmpty {
                            Text("No past conversations")
                                .font(look.bodyFont(scale: bodyScale))
                                .foregroundStyle(look.mutedInk)
                                .frame(maxWidth: .infinity, minHeight: rowPitch, alignment: .leading)
                                .padding(.horizontal, 22)
                        }
                        ForEach(conversations) { conversation in
                            Button {
                                onOpen(conversation.id)
                            } label: {
                                Text(conversation.title)
                                    .font(look.bodyFont(scale: bodyScale))
                                    .foregroundStyle(look.ink)
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity, minHeight: rowPitch, alignment: .leading)
                                    .padding(.horizontal, 22)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.bottom, 104)
                }
                .scrollIndicators(.hidden)
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Past conversations")
            }
        }
        .overlay(alignment: .topTrailing) {
            GlassCircleButton(
                label: "Close",
                look: look,
                reduceTransparency: reduceTransparency,
                leadingHit: true,
                action: onClose
            ) {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
            }
            .fixedSize()
            .padding(.trailing, 16)
            .padding(.top, 6)
        }
        .overlay(alignment: .bottomLeading) {
            GlassCircleButton(
                label: "Settings",
                look: look,
                reduceTransparency: reduceTransparency,
                hitUp: true,
                action: onSettings
            ) {
                Image(systemName: "gearshape")
                    .font(.system(size: 18, weight: .medium))
            }
            .fixedSize()
            .padding(.leading, 18)
            .padding(.bottom, 8)
        }
        .overlay(alignment: .bottomTrailing) {
            ChatPillButton(
                look: look,
                reduceTransparency: reduceTransparency,
                action: onNew
            )
            .fixedSize()
            .padding(.trailing, 18)
            .padding(.bottom, 8)
        }
        .accessibilityAction(.escape, onClose)
    }
}

struct GlassCircleButton<Icon: View>: View {
    var label: String
    var look: QuinnTheme
    var reduceTransparency: Bool
    var leadingHit: Bool = false
    var hitUp: Bool = false
    var action: () -> Void
    @ViewBuilder var icon: () -> Icon

    @ScaledMetric(relativeTo: .body) private var visual: CGFloat = 44
    @ScaledMetric(relativeTo: .body) private var hit: CGFloat = 72

    var body: some View {
        let extra = max(0, hit - visual)
        face
            .padding(.top, hitUp ? extra : 0)
            .padding(.bottom, hitUp ? 0 : extra)
            .padding(.trailing, leadingHit ? 0 : extra)
            .padding(.leading, leadingHit ? extra : 0)
            .contentShape(Rectangle())
            .onTapGesture(perform: action)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, action)
    }

    @ViewBuilder
    private var face: some View {
        if look.usesGlass && !reduceTransparency {
            Button(action: action) {
                icon()
                    .foregroundStyle(look.ink)
                    .frame(width: visual - 10, height: visual - 10)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .controlSize(.small)
            .fixedSize()
        } else {
            icon()
                .foregroundStyle(look.ink)
                .frame(width: visual, height: visual)
                .modifier(QuinnCircleChrome(theme: look, reduceTransparency: reduceTransparency))
        }
    }
}

struct ChatPillButton: View {
    var look: QuinnTheme
    var reduceTransparency: Bool
    var action: () -> Void

    @ScaledMetric(relativeTo: .body) private var textSize: CGFloat = 17
    @ScaledMetric(relativeTo: .body) private var hit: CGFloat = 72

    var body: some View {
        face
            .fixedSize()
            .padding(.top, max(0, hit - 52))
            .contentShape(Rectangle())
            .onTapGesture(perform: action)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("New chat")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, action)
    }

    private var label: some View {
        HStack(spacing: 8) {
            Image(systemName: "square.and.pencil")
                .font(.system(size: textSize, weight: .medium))
            Text("Chat")
                .font(.system(size: textSize, weight: .semibold, design: look.controlDesign))
        }
        .foregroundStyle(look.sendArrow)
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private var face: some View {
        if look.usesGlass && !reduceTransparency {
            Button(action: action) {
                label
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.small)
            .tint(look.sendFill)
        } else {
            label
                .background(look.sendFill, in: Capsule())
                .overlay {
                    Capsule().strokeBorder(look.sendFill, lineWidth: look.controlStrokeWidth)
                }
                .modifier(QuinnSurfaceLift(theme: look, shape: .capsule))
        }
    }
}

struct TwoLineMark: View {
    @ScaledMetric(relativeTo: .body) private var lineWidth: CGFloat = 18
    @ScaledMetric(relativeTo: .body) private var lineWeight: CGFloat = 2
    @ScaledMetric(relativeTo: .body) private var gap: CGFloat = 5

    var body: some View {
        VStack(spacing: gap) {
            Capsule().frame(width: lineWidth, height: lineWeight)
            Capsule().frame(width: lineWidth, height: lineWeight)
        }
        .accessibilityHidden(true)
    }
}

func launchFlag(_ name: String) -> Bool {
    ProcessInfo.processInfo.arguments.contains(name)
}

func launchValue(_ name: String) -> String? {
    let args = ProcessInfo.processInfo.arguments
    guard let index = args.firstIndex(of: name) else {
        return nil
    }
    let next = args.index(after: index)
    guard next < args.endIndex else {
        return nil
    }
    let value = args[next]
    if value.hasPrefix("-") {
        return nil
    }
    return value
}
