// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation

/// On-device chats. Questions are sent so Quinn can answer, then saved here.
struct ConversationLog: Codable, Equatable {
    var conversations: [Conversation]
    var activeId: UUID?

    init(conversations: [Conversation] = [], activeId: UUID? = nil) {
        self.conversations = conversations
        self.activeId = activeId
    }
}

struct Conversation: Codable, Equatable, Identifiable {
    var id: UUID
    var title: String
    var updatedAt: Date
    var messages: [ChatLine]
}

struct ChatLine: Codable, Equatable, Identifiable {
    var id: UUID
    var fromQuinn: Bool
    var text: String
    var sentAt: Date
    var photoJPEG: Data? = nil
}

/// First thing someone sees on a blank chat.
let firstOpenGreeting =
    "Hi, I'm Quinn. Tap Speak to talk, take a photo of a letter or screen, or type a question below."

/// A quiet stretch this long starts a fresh chat. The old one stays in the list.
let conversationIdleSeconds: TimeInterval = 2 * 60 * 60

func conversationLogURL() -> URL {
    let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    let folder = root.appendingPathComponent("Quinn", isDirectory: true)
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder.appendingPathComponent("conversations.json")
}

func loadConversationLog(from url: URL) -> ConversationLog {
    guard let data = try? Data(contentsOf: url) else {
        return ConversationLog()
    }
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    return (try? decoder.decode(ConversationLog.self, from: data)) ?? ConversationLog()
}

func saveConversationLog(_ log: ConversationLog, to url: URL) {
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    guard let data = try? encoder.encode(log) else {
        return
    }
    try? data.write(to: url, options: .atomic)
}

func newestFirst(_ conversations: [Conversation]) -> [Conversation] {
    conversations.sorted { $0.updatedAt > $1.updatedAt }
}

func activeConversation(in log: ConversationLog) -> Conversation? {
    guard let id = log.activeId else {
        return nil
    }
    return log.conversations.first { $0.id == id }
}

func latestQuinnLine(in log: ConversationLog) -> ChatLine? {
    activeConversation(in: log)?.messages.last { $0.fromQuinn }
}

/// Drops the active chat after a long pause. The chat itself stays in the list.
func retireIfIdle(_ log: ConversationLog, now: Date, idle: TimeInterval) -> ConversationLog {
    guard let current = activeConversation(in: log) else {
        return log
    }
    if now.timeIntervalSince(current.updatedAt) < idle {
        return log
    }
    var next = log
    next.activeId = nil
    return next
}

func startFresh(_ log: ConversationLog) -> ConversationLog {
    var next = log
    next.activeId = nil
    return next
}

/// Opening a past chat counts as activity, so the next question stays in it.
func openConversation(_ id: UUID, log: ConversationLog, now: Date) -> ConversationLog {
    var next = log
    guard let index = next.conversations.firstIndex(where: { $0.id == id }) else {
        return log
    }
    next.conversations[index].updatedAt = now
    next.activeId = id
    return next
}

func sendQuestion(
    _ raw: String,
    photoJPEG: Data? = nil,
    log: ConversationLog,
    now: Date
) -> ConversationLog {
    let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    if text.isEmpty && photoJPEG == nil {
        return log
    }
    let shown = text.isEmpty ? "Photo" : text
    return appendUserQuestion(shown, photoJPEG: photoJPEG, log: log, now: now)
}

func appendUserQuestion(
    _ text: String,
    photoJPEG: Data? = nil,
    log: ConversationLog,
    now: Date
) -> ConversationLog {
    var next = retireIfIdle(log, now: now, idle: conversationIdleSeconds)
    let question = ChatLine(id: UUID(), fromQuinn: false, text: text, sentAt: now, photoJPEG: photoJPEG)
    if let id = next.activeId, let index = next.conversations.firstIndex(where: { $0.id == id }) {
        next.conversations[index].messages.append(question)
        next.conversations[index].updatedAt = now
        return next
    }
    let created = Conversation(
        id: UUID(),
        title: conversationTitle(text),
        updatedAt: now,
        messages: [question]
    )
    next.conversations.append(created)
    next.activeId = created.id
    return next
}

func appendQuinnReply(
    _ text: String,
    to conversationId: UUID,
    log: ConversationLog,
    now: Date
) -> ConversationLog {
    var next = log
    guard let index = next.conversations.firstIndex(where: { $0.id == conversationId }) else {
        return log
    }
    let reply = ChatLine(id: UUID(), fromQuinn: true, text: text, sentAt: now)
    next.conversations[index].messages.append(reply)
    next.conversations[index].updatedAt = now
    return next
}

func historyTurns(in log: ConversationLog, limit: Int = 12) -> [(role: String, text: String)] {
    let messages = activeConversation(in: log)?.messages ?? []
    return messages.suffix(limit).compactMap { line in
        let text = line.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            return nil
        }
        return (role: line.fromQuinn ? "assistant" : "user", text: text)
    }
}

func conversationTitle(_ text: String) -> String {
    let line = text.split(whereSeparator: \.isNewline).first.map(String.init) ?? text
    if line.count <= 60 {
        return line
    }
    return String(line.prefix(60))
}

/// Example chats for a simulator launch. Ignored unless `-SeedHistory` is passed.
func seededLog(now: Date) -> ConversationLog {
    let titles = [
        "Bristol Tech Companies",
        "Email Storage Architecture",
        "Lenny's PM Skills",
        "Apple Subscription Offer Codes",
        "Santa Costume Edit",
        "Christmas Sleigh Setting",
        "Simple AI UX",
        "BBC Licence Revenue Analysis",
    ]
    let conversations = titles.enumerated().map { index, title in
        let sentAt = now.addingTimeInterval(TimeInterval(-(index + 1) * 3_600))
        return Conversation(
            id: UUID(),
            title: title,
            updatedAt: sentAt,
            messages: [
                ChatLine(id: UUID(), fromQuinn: false, text: title, sentAt: sentAt),
            ]
        )
    }
    return ConversationLog(conversations: conversations, activeId: nil)
}
