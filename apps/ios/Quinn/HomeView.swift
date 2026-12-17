// SPDX-License-Identifier: Apache-2.0 OR MIT

import SwiftUI
import UIKit

struct HomeView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @State private var log = ConversationLog()
    @State private var draft = ""
    @State private var sidebarOpen = false
    @State private var holdingMic = false
    @State private var listening = false
    @State private var showCamera = false
    @State private var cameraMessage: String?
    @State private var loaded = false

    var body: some View {
        let colors = palette(for: scheme)
        ZStack {
            HomeScreen(
                colors: colors,
                messages: activeConversation(in: log)?.messages ?? [],
                draft: $draft,
                holdingMic: holdingMic,
                listening: listening,
                reduceTransparency: reduceTransparency,
                onMenu: { sidebarOpen = true },
                onCamera: openCamera,
                onMicChanged: micChanged,
                onMicEnded: { holdingMic = false },
                onToggleListening: toggleListening,
                onSend: sendDraft
            )
            .accessibilityHidden(sidebarOpen)
            if sidebarOpen {
                HistoryPanel(
                    colors: colors,
                    conversations: newestFirst(log.conversations),
                    onClose: { sidebarOpen = false },
                    onNew: {
                        log = startFresh(log)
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
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: sidebarOpen)
        .onAppear(perform: loadIfNeeded)
        .onChange(of: scenePhase) { phase in
            guard phase == .active, loaded else {
                return
            }
            let retired = retireIfIdle(log, now: Date(), idle: conversationIdleSeconds)
            if retired != log {
                log = retired
                save()
            }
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
        log = retireIfIdle(
            loadConversationLog(from: conversationLogURL()),
            now: Date(),
            idle: conversationIdleSeconds
        )
        save()
    }

    private func save() {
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
    let reduceTransparency: Bool
    let onMenu: () -> Void
    let onCamera: () -> Void
    let onMicChanged: () -> Void
    let onMicEnded: () -> Void
    let onToggleListening: () -> Void
    let onSend: () -> Void

    private var speaking: Bool { holdingMic || listening }
    private var target: CGFloat { CGFloat(QuinnTokens.minTouchTargetPt) }

    var body: some View {
        ZStack {
            colors.background.ignoresSafeArea()
            RadialGradient(
                colors: [
                    colors.glow.opacity(QuinnTokens.glowOpacity),
                    colors.glow.opacity(0),
                ],
                center: .bottom,
                startRadius: 0,
                endRadius: 520
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            VStack(spacing: 0) {
                HStack {
                    iconButton("line.3.horizontal", label: "Menu", action: onMenu)
                    Spacer(minLength: 0)
                }
                .padding(.leading, 4)

                if messages.isEmpty {
                    Text(greeting(at: Date()))
                        .modifier(ScaledBody())
                        .foregroundStyle(colors.text)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.horizontal, QuinnTokens.spacingPt)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: QuinnTokens.spacingPt) {
                            ForEach(messages) { line in
                                Text(line.text)
                                    .modifier(ScaledBody(weight: line.fromQuinn ? .regular : .semibold))
                                    .foregroundStyle(colors.text)
                                    .frame(
                                        maxWidth: .infinity,
                                        alignment: line.fromQuinn ? .leading : .trailing
                                    )
                                    .accessibilityLabel(line.fromQuinn ? "Quinn. \(line.text)" : "You. \(line.text)")
                            }
                        }
                        .padding(QuinnTokens.spacingPt)
                    }
                }

                pill
                    .padding(.horizontal, QuinnTokens.spacingPt)
                    .padding(.bottom, QuinnTokens.spacingPt)
            }
        }
    }

    private var pillFill: Color {
        reduceTransparency ? colors.pillFill : colors.pillFill.opacity(QuinnTokens.pillFillOpacity)
    }

    private var pill: some View {
        HStack(spacing: 0) {
            iconButton("camera", label: "Take a photo to check", action: onCamera)
            TextField(
                "",
                text: $draft,
                prompt: Text(speaking ? "Listening" : "Ask Quinn")
                    .foregroundColor(colors.secondaryText)
            )
            .textFieldStyle(.plain)
            .modifier(ScaledBody())
            .foregroundStyle(colors.text)
            .submitLabel(.send)
            .onSubmit(onSend)
            .frame(maxWidth: .infinity, minHeight: target)
            .accessibilityLabel("Ask Quinn")
            .accessibilityValue(speaking ? "Listening" : "")
            mic
        }
        .frame(minHeight: target)
        .background(pillFill)
        .clipShape(RoundedRectangle(cornerRadius: CGFloat(QuinnTokens.pillRadiusPt), style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: CGFloat(QuinnTokens.pillRadiusPt), style: .continuous)
                .strokeBorder(colors.pillStroke, lineWidth: 1)
        )
    }

    private var mic: some View {
        Image(systemName: speaking ? "mic.fill" : "mic")
            .font(.system(size: CGFloat(QuinnTokens.iconPt), weight: .medium))
            .foregroundStyle(colors.text)
            .frame(width: target, height: target)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in onMicChanged() }
                    .onEnded { _ in onMicEnded() }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(speaking ? "Listening" : "Speak your question")
            .accessibilityHint("Press and hold to speak. Double tap to start or stop.")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(onToggleListening)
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

    private func iconButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: CGFloat(QuinnTokens.iconPt), weight: .medium))
                .frame(width: target, height: target)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(colors.text)
        .accessibilityLabel(label)
    }
}

struct HistoryPanel: View {
    let colors: QuinnPalette
    let conversations: [Conversation]
    let onClose: () -> Void
    let onNew: () -> Void
    let onOpen: (UUID) -> Void

    private var target: CGFloat { CGFloat(QuinnTokens.minTouchTargetPt) }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            colors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Spacer(minLength: 0)
                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: CGFloat(QuinnTokens.iconPt), weight: .medium))
                            .frame(width: target, height: target)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(colors.text)
                    .accessibilityLabel("Close")
                }
                .padding(.trailing, 4)

                ScrollView {
                    VStack(spacing: 0) {
                        row("New chat", action: onNew)
                        if conversations.isEmpty {
                            Text("No past conversations")
                                .modifier(ScaledBody())
                                .foregroundStyle(colors.secondaryText)
                                .frame(maxWidth: .infinity, minHeight: target, alignment: .leading)
                                .padding(.horizontal, 24)
                        }
                        ForEach(conversations) { conversation in
                            row(conversation.title) {
                                onOpen(conversation.id)
                            }
                        }
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Past conversations")
            }
        }
    }

    private func row(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .modifier(ScaledBody())
                .foregroundStyle(colors.text)
                .lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: target, alignment: .leading)
                .padding(.horizontal, 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
