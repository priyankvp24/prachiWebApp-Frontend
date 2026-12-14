import Foundation

/// Talks to the same Render backend the website uses.
enum API {
    static let baseURL = URL(string: "https://prachiwebappbackend.onrender.com")!

    struct Failure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    private static let session: URLSession = {
        let config = URLSessionConfiguration.default
        // Render's free tier can take a while to wake up.
        config.timeoutIntervalForRequest = 60
        return URLSession(configuration: config)
    }()

    private static func url(_ path: String) -> URL {
        baseURL.appendingPathComponent(path.hasPrefix("/") ? String(path.dropFirst()) : path)
    }

    static func get<T: Decodable>(_ path: String, as type: T.Type = T.self) async throws -> T {
        let (data, response) = try await session.data(from: url(path))
        try check(response, data)
        return try JSONDecoder().decode(T.self, from: data)
    }

    @discardableResult
    static func post(_ path: String, json: [String: Any]? = nil) async throws -> [String: Any] {
        var request = URLRequest(url: url(path))
        request.httpMethod = "POST"
        if let json {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: json)
        }
        let (data, response) = try await session.data(for: request)
        let body = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        try check(response, data, body: body)
        return body
    }

    private static func check(_ response: URLResponse, _ data: Data, body: [String: Any]? = nil) throws {
        guard let http = response as? HTTPURLResponse else { return }
        guard (200..<300).contains(http.statusCode) else {
            let parsed = body ?? ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any])
            let message = parsed?["error"] as? String ?? "Server error (\(http.statusCode))"
            throw Failure(message: message)
        }
    }

    /// Fire-and-forget push to the backend's notify endpoints (tree planted / died).
    static func notify(_ event: String, minutes: Int, ordinal: Int, subject: String? = nil) {
        var body: [String: Any] = ["minutes": minutes, "ordinal": ordinal]
        if let subject { body["subject"] = subject }
        let payload = body
        Task.detached {
            _ = try? await post("/api/notify/\(event)", json: payload)
        }
    }
}

// MARK: - iCloud shared album

struct Photo: Identifiable, Hashable, Decodable {
    let id: String
    let filename: String?
    let thumbnailURL: URL?
    let fullURL: URL?
    let fetchedAt: String?

    /// Best URL for a grid cell.
    var gridURL: URL? { thumbnailURL ?? fullURL }
    /// Best URL for full-screen viewing.
    var largeURL: URL? { fullURL ?? thumbnailURL }

    private enum CodingKeys: String, CodingKey {
        case id, filename
        case thumbnailURL = "thumbnail_url"
        case fullURL = "full_url"
        case fetchedAt = "fetched_at"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let s = try? c.decode(String.self, forKey: .id) {
            id = s
        } else if let i = try? c.decode(Int.self, forKey: .id) {
            id = String(i)
        } else {
            id = UUID().uuidString
        }
        filename = try? c.decodeIfPresent(String.self, forKey: .filename)
        thumbnailURL = (try? c.decodeIfPresent(String.self, forKey: .thumbnailURL)).flatMap { URL(string: $0) }
        fullURL = (try? c.decodeIfPresent(String.self, forKey: .fullURL)).flatMap { URL(string: $0) }
        fetchedAt = try? c.decodeIfPresent(String.self, forKey: .fetchedAt)
    }
}

struct AlbumInfo: Decodable {
    let configured: Bool
    let albumURL: String?
    let lastFetched: String?

    private enum CodingKeys: String, CodingKey {
        case configured
        case albumURL = "album_url"
        case lastFetched = "last_fetched"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        configured = (try? c.decode(Bool.self, forKey: .configured)) ?? false
        albumURL = try? c.decodeIfPresent(String.self, forKey: .albumURL)
        lastFetched = try? c.decodeIfPresent(String.self, forKey: .lastFetched)
    }
}

extension API {
    static func photos() async throws -> [Photo] { try await get("/api/icloud/photos") }
    static func album() async throws -> AlbumInfo { try await get("/api/icloud/album") }
    static func saveAlbum(_ url: String) async throws { try await post("/api/icloud/album", json: ["album_url": url]) }
    static func refreshAlbum() async throws -> Int {
        let body = try await post("/api/icloud/fetch")
        return body["photos_fetched"] as? Int ?? 0
    }
    static func clearAlbum() async throws { try await post("/api/icloud/clear") }
}

/// Parses the backend's timestamps (ISO 8601 with or without fractional seconds).
enum ServerDate {
    static func parse(_ string: String?) -> Date? {
        guard let string else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = iso.date(from: string) { return d }
        iso.formatOptions = [.withInternetDateTime]
        if let d = iso.date(from: string) { return d }
        let plain = DateFormatter()
        plain.locale = Locale(identifier: "en_US_POSIX")
        plain.timeZone = TimeZone(identifier: "UTC")
        for format in ["yyyy-MM-dd'T'HH:mm:ss.SSSSSS", "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd HH:mm:ss"] {
            plain.dateFormat = format
            if let d = plain.date(from: string) { return d }
        }
        return nil
    }
}
