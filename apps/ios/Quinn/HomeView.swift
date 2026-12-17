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
    @State private var holdingMic = false
    @State private var listening = false
    @State private var showCamera = false
    @State private var cameraMessage: String?
    @State private var loaded = false

    init() {
        let seededNow = launchFlag("-SeedHistory")
        _seeded = State(initialValue: seededNow)
        _log = State(initialValue: seededNow ? seededLog(now: Date()) : ConversationLog())
        _draft = State(initialValue: launchValue("-Draft") ?? "")
        _sidebarOpen = State(initialValue: launchFlag("-OpenSidebar"))
    }

    var body: some View {
        let colors = palette(for: scheme)
        ZStack {
            HomeScreen(
                colors: colors,
                messages: activeConversation(in: log)?.messages ?? [],
                draft: $draft,
                holdingMic: holdingMic,
                listening: listening,
                reduceMotion: reduceMotion,
                reduceTransparency: reduceTransparency,
                onMenu: { sidebarOpen = true },
                onCamera: openCamera,
                onMicChanged: micChanged,
                onMicEnded: { holdingMic = false },
                onToggleListening: toggleListening,
                onSend: sendDraft
            )
            .accessibilityHidden(sidebarOpen)
            .allowsHitTesting(!sidebarOpen)

            if sidebarOpen {
                Sidebar(
                    colors: colors,
                    conversations: newestFirst(log.conversations),
                    reduceTransparency: reduceTransparency,
                    onClose: { sidebarOpen = false },
                    onNew: {
                        log = startFresh(log)
                        draft = ""
                        holdingMic = false
                        listening = false
                        save()
                        sidebarOpen = false
                    },
                    onOpen: { id in
                        log = openConversation(id, log: log, now: Date())
                        save()
                        sidebarOpen = false
                    }
                )
                .transition(reduceMotion ? .identity : .move(edge: .leading))
                .zIndex(1)
            }
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.36), value: sidebarOpen)
        .onAppear(perform: loadIfNeeded)
        .onChange(of: scenePhase) { _, phase in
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
            if !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                holdingMic = false
                listening = false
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
            CameraCapture { tookPhoto in
                showCamera = false
                if tookPhoto {
                    commit(appendExchange("Photo to check", log: log, now: Date()))
                }
            }
        }
        .alert(cameraMessage ?? "", isPresented: cameraAlertPresented) {
            Button("OK", role: .cancel) {}
        }
    }

    private var cameraAlertPresented: Binding<Bool> {
        Binding(
            get: { cameraMessage != nil },
            set: { show in
                if !show {
                    cameraMessage = nil
                }
            }
        )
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
        let next = sendQuestion(draft, log: log, now: Date())
        if next != log {
            draft = ""
            holdingMic = false
            listening = false
            commit(next)
        }
    }

    private func openCamera() {
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            showCamera = true
        } else {
            cameraMessage = "This phone has no camera to open."
        }
    }

    private func micChanged() {
        if !holdingMic {
            holdingMic = true
            playTalkHaptic()
        }
    }

    private func toggleListening() {
        listening.toggle()
        if listening {
            playTalkHaptic()
        }
    }

    private func playTalkHaptic() {
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.prepare()
        generator.impactOccurred(intensity: 1)
    }
}

struct HomeScreen: View {
    let colors: QuinnPalette
    let messages: [ChatLine]
    @Binding var draft: String
    let holdingMic: Bool
    let listening: Bool
    let reduceMotion: Bool
    let reduceTransparency: Bool
    let onMenu: () -> Void
    let onCamera: () -> Void
    let onMicChanged: () -> Void
    let onMicEnded: () -> Void
    let onToggleListening: () -> Void
    let onSend: () -> Void

    @Namespace private var composerNamespace
    @ScaledMetric(relativeTo: .title) private var greetingScale: CGFloat = 1
    @ScaledMetric(relativeTo: .body) private var bodyScale: CGFloat = 1
    @ScaledMetric(relativeTo: .title2) private var iconScale: CGFloat = 1

    private var greetingSize: CGFloat { greetingScale * QuinnTokens.greetingPt }
    private var bodySize: CGFloat { bodyScale * QuinnTokens.bodyPt }
    private var iconSize: CGFloat { iconScale * QuinnTokens.iconPt }
    private var composerHeight: CGFloat { bodyScale * QuinnTokens.composerHeightPt }
    private var speaking: Bool { holdingMic || listening }
    private var hasText: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ZStack {
            colors.background.ignoresSafeArea()
            HomeGlow(colors: colors).ignoresSafeArea()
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
                reduceTransparency: reduceTransparency,
                solid: colors.chromeSolid,
                foreground: colors.text,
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
            Text(greeting(at: Date()))
                .font(.system(size: greetingSize, weight: .regular))
                .foregroundStyle(colors.text)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 28)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Color.clear.frame(height: 100)
        }
    }

    private var transcript: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                ForEach(messages) { line in
                    message(line)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 8)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func message(_ line: ChatLine) -> some View {
        Text(line.text)
            .font(.system(size: bodySize))
            .foregroundStyle(colors.text)
            .padding(.horizontal, line.fromQuinn ? 0 : 14)
            .padding(.vertical, line.fromQuinn ? 2 : 10)
            .background {
                if !line.fromQuinn {
                    Capsule().fill(colors.pillSolid)
                }
            }
            .frame(maxWidth: .infinity, alignment: line.fromQuinn ? .leading : .trailing)
            .accessibilityLabel(line.fromQuinn ? "Quinn. \(line.text)" : "You. \(line.text)")
    }

    private var composer: some View {
        Group {
            if reduceTransparency {
                composerBar
                    .background(colors.pillSolid, in: Capsule())
                    .overlay {
                        Capsule().strokeBorder(colors.stroke, lineWidth: 1)
                    }
            } else {
                GlassEffectContainer(spacing: 12) {
                    composerBar
                        .glassEffect(.regular.tint(colors.pillTint).interactive(), in: .capsule)
                }
            }
        }
        .padding(.horizontal, CGFloat(QuinnTokens.marginPt))
        .padding(.bottom, 4)
    }

    private var composerBar: some View {
        HStack(spacing: 0) {
            cameraButton
            field
            actionSlot
        }
        .padding(.leading, 6)
        .padding(.trailing, 8)
        .frame(maxWidth: .infinity)
        .frame(height: composerHeight)
    }

    private var cameraButton: some View {
        Button(action: onCamera) {
            Image(systemName: "camera")
                .font(.system(size: iconSize, weight: .regular))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(colors.text)
        .frame(width: 52)
        .accessibilityLabel("Take a photo to check")
    }

    private var field: some View {
        TextField(
            "",
            text: $draft,
            prompt: Text("Ask Quinn").foregroundColor(colors.secondaryText)
        )
        .font(.system(size: bodySize))
        .foregroundStyle(colors.text)
        .tint(colors.text)
        .textFieldStyle(.plain)
        .submitLabel(.send)
        .lineLimit(1)
        .onSubmit(onSend)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityLabel("Ask Quinn")
    }

    private var actionSlot: some View {
        Group {
            if hasText {
                sendButton
                    .glassEffectID("composer-action", in: composerNamespace)
                    .glassEffectTransition(reduceMotion ? .identity : .matchedGeometry)
            } else {
                micButton
                    .glassEffectID("composer-action", in: composerNamespace)
                    .glassEffectTransition(reduceMotion ? .identity : .matchedGeometry)
            }
        }
        .frame(width: 56, height: composerHeight)
        .animation(reduceMotion ? nil : .smooth(duration: 0.28), value: hasText)
    }

    private var sendButton: some View {
        Button(action: onSend) {
            Image(systemName: "arrow.up")
                .font(.system(size: 16, weight: .bold))
                .frame(width: 34, height: 34)
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.circle)
        .controlSize(.small)
        .tint(colors.chat)
        .fixedSize()
        .accessibilityLabel("Send")
    }

    private var micButton: some View {
        Image(systemName: speaking ? "mic.fill" : "mic")
            .font(.system(size: iconSize, weight: .regular))
            .foregroundStyle(colors.text)
            .frame(width: 36, height: 36)
            .glassEffect(.identity, in: .circle)
            .frame(width: 56, height: composerHeight)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in onMicChanged() }
                    .onEnded { _ in onMicEnded() }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(speaking ? "Listening" : "Speak your question")
            .accessibilityValue(speaking ? "Listening" : "")
            .accessibilityHint("Press and hold to speak. Double tap to start or stop.")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, onToggleListening)
            .accessibilityAction(named: Text("Start speaking")) {
                if !listening {
                    onToggleListening()
                }
            }
            .accessibilityAction(named: Text("Stop speaking")) {
                if listening {
                    onToggleListening()
                }
            }
    }
}

struct HomeGlow: View {
    let colors: QuinnPalette

    var body: some View {
        ZStack {
            LinearGradient(
                stops: [
                    .init(color: colors.background, location: 0),
                    .init(color: colors.background, location: 0.62),
                    .init(color: colors.glowMid.opacity(0.40), location: 0.76),
                    .init(color: colors.glowMid, location: 0.88),
                    .init(color: colors.glow.opacity(0.92), location: 1),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            Ellipse()
                .fill(colors.glow.opacity(0.55))
                .frame(maxWidth: .infinity)
                .frame(height: 180)
                .blur(radius: 36)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .offset(y: 48)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct Sidebar: View {
    let colors: QuinnPalette
    let conversations: [Conversation]
    let reduceTransparency: Bool
    let onClose: () -> Void
    let onNew: () -> Void
    let onOpen: (UUID) -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var titleScale: CGFloat = 1
    @ScaledMetric(relativeTo: .footnote) private var sectionScale: CGFloat = 1
    @ScaledMetric(relativeTo: .body) private var bodyScale: CGFloat = 1

    private var titleSize: CGFloat { titleScale * QuinnTokens.titlePt }
    private var sectionSize: CGFloat { sectionScale * QuinnTokens.sectionPt }
    private var bodySize: CGFloat { bodyScale * QuinnTokens.bodyPt }
    private var rowPitch: CGFloat { max(bodySize + 18, bodyScale * QuinnTokens.rowPitchPt) }

    var body: some View {
        ZStack {
            colors.background.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 0) {
                Text("Quinn")
                    .font(.system(size: titleSize, weight: .medium))
                    .foregroundStyle(colors.text)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(.leading, 22)
                    .padding(.trailing, 84)
                    .padding(.top, 6)
                    .accessibilityAddTraits(.isHeader)

                Text("Recent")
                    .font(.system(size: sectionSize, weight: .medium))
                    .foregroundStyle(colors.mutedText)
                    .padding(.leading, 22)
                    .padding(.top, 26)
                    .padding(.bottom, 6)
                    .accessibilityAddTraits(.isHeader)

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if conversations.isEmpty {
                            Text("No past conversations")
                                .font(.system(size: bodySize))
                                .foregroundStyle(colors.mutedText)
                                .frame(maxWidth: .infinity, minHeight: rowPitch, alignment: .leading)
                                .padding(.horizontal, 22)
                        }
                        ForEach(conversations) { conversation in
                            Button {
                                onOpen(conversation.id)
                            } label: {
                                Text(conversation.title)
                                    .font(.system(size: bodySize))
                                    .foregroundStyle(colors.text)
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
                reduceTransparency: reduceTransparency,
                solid: colors.chromeSolid,
                foreground: colors.text,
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
        .overlay(alignment: .bottomTrailing) {
            ChatPillButton(
                reduceTransparency: reduceTransparency,
                tint: colors.chat,
                solid: colors.chat,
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
    var reduceTransparency: Bool
    var solid: Color
    var foreground: Color
    var leadingHit: Bool = false
    var action: () -> Void
    @ViewBuilder var icon: () -> Icon

    @ScaledMetric(relativeTo: .body) private var visual: CGFloat = 44
    @ScaledMetric(relativeTo: .body) private var hit: CGFloat = 72

    var body: some View {
        let extra = max(0, hit - visual)
        face
            .padding(.bottom, extra)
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
        if reduceTransparency {
            icon()
                .foregroundStyle(foreground)
                .frame(width: visual, height: visual)
                .background(solid, in: Circle())
        } else {
            Button(action: action) {
                icon()
                    .foregroundStyle(foreground)
                    .frame(width: visual - 10, height: visual - 10)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .controlSize(.small)
            .fixedSize()
        }
    }
}

struct ChatPillButton: View {
    var reduceTransparency: Bool
    var tint: Color
    var solid: Color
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
                .font(.system(size: textSize, weight: .semibold))
        }
        .foregroundStyle(Color.white)
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private var face: some View {
        if reduceTransparency {
            label.background(solid, in: Capsule())
        } else {
            Button(action: action) {
                label
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.small)
            .tint(tint)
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
