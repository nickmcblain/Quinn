// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

let quinnAPIFallbackBaseURL = "https://quinn-api-production-b1b921a2.up.railway.app"
let quinnDeviceIdKey = "quinnDeviceId"
let quinnAskTimeout: TimeInterval = 45

struct QuinnAskPhoto: Encodable, Sendable {
    var mimeType: String
    var base64: String
}

struct QuinnHistoryTurn: Encodable, Sendable {
    var role: String
    var text: String
}

struct QuinnAskRequest: Encodable, Sendable {
    var deviceId: String
    var question: String
    var photo: QuinnAskPhoto?
    var history: [QuinnHistoryTurn]?
}

struct QuinnAskSuccess: Decodable, Sendable {
    var answer: String
    var remaining: Int
}

struct QuinnAskFailureBody: Decodable, Sendable {
    var message: String?
}

enum QuinnAskOutcome: Sendable {
    case answered(String)
    case failed(String)
}

func quinnAPIBaseURL(bundle: Bundle = .main) -> URL {
    let configured = (bundle.object(forInfoDictionaryKey: "QUINN_API_BASE_URL") as? String)?
        .trimmingCharacters(in: .whitespacesAndNewlines)
    let raw: String
    if let configured, !configured.isEmpty {
        raw = configured
    } else {
        raw = quinnAPIFallbackBaseURL
    }
    if let url = URL(string: raw) {
        return url
    }
    return URL(string: "https://quinn-api-production-b1b921a2.up.railway.app")!
}

func quinnDeviceId(defaults: UserDefaults = .standard) -> String {
    if let existing = defaults.string(forKey: quinnDeviceIdKey)?.trimmingCharacters(in: .whitespacesAndNewlines),
       !existing.isEmpty
    {
        return existing
    }
    let created = UUID().uuidString
    defaults.set(created, forKey: quinnDeviceIdKey)
    return created
}

func askQuinn(
    question: String,
    photoJPEG: Data?,
    history: [QuinnHistoryTurn],
    session: URLSession = .shared,
    baseURL: URL = quinnAPIBaseURL(),
    deviceId: String = quinnDeviceId()
) async -> QuinnAskOutcome {
    let endpoint = baseURL.appendingPathComponent("ask")
    var request = URLRequest(url: endpoint, timeoutInterval: quinnAskTimeout)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")

    let photo = photoJPEG.map { QuinnAskPhoto(mimeType: "image/jpeg", base64: $0.base64EncodedString()) }
    let payload = QuinnAskRequest(
        deviceId: deviceId,
        question: question,
        photo: photo,
        history: history.isEmpty ? nil : history
    )

    do {
        request.httpBody = try JSONEncoder().encode(payload)
        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 200, let success = try? JSONDecoder().decode(QuinnAskSuccess.self, from: data) {
            let answer = success.answer.trimmingCharacters(in: .whitespacesAndNewlines)
            if !answer.isEmpty {
                return .answered(answer)
            }
        }
        if let failure = try? JSONDecoder().decode(QuinnAskFailureBody.self, from: data),
           let message = failure.message?.trimmingCharacters(in: .whitespacesAndNewlines),
           !message.isEmpty
        {
            return .failed(message)
        }
        return .failed(plainAskFailure(status: status))
    } catch {
        return .failed(plainNetworkFailure(error))
    }
}

func plainNetworkFailure(_ error: Error) -> String {
    let urlError = error as? URLError
    switch urlError?.code {
    case .timedOut:
        return "Quinn took too long to answer. Please try again."
    case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
        return "Quinn couldn't connect. Please check the internet and try again."
    default:
        return "Quinn couldn't get an answer just now. Please try again."
    }
}

func plainAskFailure(status: Int) -> String {
    if status == 429 {
        return "You have used today's questions. Please try again tomorrow."
    }
    return "Quinn couldn't get an answer just now. Please try again."
}
