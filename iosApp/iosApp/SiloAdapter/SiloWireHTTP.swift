import Foundation

// Minimal Silo `/api/v2` HTTP helper for the clean-room catalog transport.
// Built against the public API contract (Bearer + X-Profile-Id). Does not reuse
// Silo Apple's HTTPClient / APIv2Client implementation.

enum SiloWireHTTPError: Error, Sendable {
    case missingServerURL
    case missingAccessToken
    case invalidURL(String)
    case badStatus(code: Int, body: String)
    case decoding(Error)
    case transport(Error)
}

struct SiloWireSession: Sendable {
    var serverURL: String
    var accessToken: String
    var profileID: String?
    var profileToken: String?
}

enum SiloWireHTTP {
    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        config.httpAdditionalHeaders = [
            "Accept": "application/json",
            "User-Agent": "KyroX-SiloAdapter/1",
        ]
        return URLSession(configuration: config)
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        return decoder
    }()

    /// Decoder for OpenAPI documents that use snake_case keys and relative
    /// artwork URLs (Home / library section payloads).
    private static func sectionsDecoder(artworkServerURL: URL?) -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        if let artworkServerURL {
            decoder.userInfo[ArtworkURLResolver.serverURLKey] = artworkServerURL
        }
        return decoder
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }()

    static func get<T: Decodable>(
        _ path: String,
        query: [String: String] = [:],
        session: SiloWireSession
    ) async throws -> T {
        try await request(method: "GET", path: path, query: query, body: nil as Data?, session: session)
    }

    /// `GET` that decodes a Home/library `SectionsResponse` with artwork
    /// resolution (same contract as Silo OpenAPI `/api/v2/home/sections`).
    static func getSectionsResponse(
        _ path: String,
        query: [String: String] = [:],
        session: SiloWireSession
    ) async throws -> SectionsResponse {
        let decoded: SectionsResponse = try await getArtworkDecoded(
            path, query: query, session: session
        )
        guard Set(decoded.sections.map(\.id)).count == decoded.sections.count,
              decoded.sections.allSatisfy({ !$0.id.isEmpty }) else {
            throw SiloWireHTTPError.badStatus(code: 500, body: "incomplete home sections")
        }
        return decoded
    }

    /// `GET` decoding OpenAPI JSON with snake_case keys + relative artwork URLs.
    static func getArtworkDecoded<T: Decodable>(
        _ path: String,
        query: [String: String] = [:],
        session: SiloWireSession
    ) async throws -> T {
        let (data, responseURL) = try await requestData(
            method: "GET", path: path, query: query, body: nil, session: session
        )
        do {
            return try sectionsDecoder(artworkServerURL: responseURL).decode(T.self, from: data)
        } catch {
            throw SiloWireHTTPError.decoding(error)
        }
    }

    /// `POST` JSON body decoding with snake_case keys + relative artwork URLs.
    static func postArtworkDecoded<Body: Encodable, T: Decodable>(
        _ path: String,
        body: Body,
        query: [String: String] = [:],
        session: SiloWireSession
    ) async throws -> T {
        let payload = try encoder.encode(body)
        let (data, responseURL) = try await requestData(
            method: "POST", path: path, query: query, body: payload, session: session
        )
        do {
            return try sectionsDecoder(artworkServerURL: responseURL).decode(T.self, from: data)
        } catch {
            throw SiloWireHTTPError.decoding(error)
        }
    }

    /// Raw `GET`/`POST` for callers that need the status-free payload bytes
    /// (catalog paging builds continuations after decode).
    static func fetchArtworkData(
        method: String,
        path: String,
        query: [String: String] = [:],
        body: Data? = nil,
        session: SiloWireSession
    ) async throws -> (Data, URL?) {
        try await requestData(method: method, path: path, query: query, body: body, session: session)
    }

    static func decodeArtwork<T: Decodable>(_ type: T.Type, data: Data, responseURL: URL?) throws -> T {
        do {
            return try sectionsDecoder(artworkServerURL: responseURL).decode(T.self, from: data)
        } catch {
            throw SiloWireHTTPError.decoding(error)
        }
    }

    static func putJSON<Body: Encodable>(
        _ path: String,
        body: Body,
        query: [String: String] = [:],
        session: SiloWireSession
    ) async throws {
        let data = try encoder.encode(body)
        try await requestNoContent(method: "PUT", path: path, query: query, body: data, session: session)
    }

    static func postJSON<Body: Encodable, T: Decodable>(
        _ path: String,
        body: Body,
        query: [String: String] = [:],
        session: SiloWireSession
    ) async throws -> T {
        let data = try encoder.encode(body)
        return try await request(method: "POST", path: path, query: query, body: data, session: session)
    }

    private static func requestNoContent(
        method: String,
        path: String,
        query: [String: String],
        body: Data?,
        session: SiloWireSession
    ) async throws {
        let url = try makeURL(serverURL: session.serverURL, path: path, query: query)
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        if let profileID = session.profileID, !profileID.isEmpty {
            request.setValue(profileID, forHTTPHeaderField: "X-Profile-Id")
        }
        if let profileToken = session.profileToken, !profileToken.isEmpty {
            request.setValue(profileToken, forHTTPHeaderField: "X-Profile-Token")
        }
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await Self.session.data(for: request)
        } catch {
            throw SiloWireHTTPError.transport(error)
        }

        guard let http = response as? HTTPURLResponse else {
            throw SiloWireHTTPError.badStatus(code: -1, body: "non-HTTP response")
        }
        guard (200..<300).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? ""
            throw SiloWireHTTPError.badStatus(code: http.statusCode, body: String(text.prefix(500)))
        }
    }

    private static func request<T: Decodable>(
        method: String,
        path: String,
        query: [String: String],
        body: Data?,
        session: SiloWireSession
    ) async throws -> T {
        let (data, _) = try await requestData(
            method: method, path: path, query: query, body: body, session: session
        )
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw SiloWireHTTPError.decoding(error)
        }
    }

    private static func requestData(
        method: String,
        path: String,
        query: [String: String],
        body: Data?,
        session: SiloWireSession
    ) async throws -> (Data, URL?) {
        let url = try makeURL(serverURL: session.serverURL, path: path, query: query)
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        if let profileID = session.profileID, !profileID.isEmpty {
            request.setValue(profileID, forHTTPHeaderField: "X-Profile-Id")
        }
        if let profileToken = session.profileToken, !profileToken.isEmpty {
            request.setValue(profileToken, forHTTPHeaderField: "X-Profile-Token")
        }
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await Self.session.data(for: request)
        } catch {
            throw SiloWireHTTPError.transport(error)
        }

        guard let http = response as? HTTPURLResponse else {
            throw SiloWireHTTPError.badStatus(code: -1, body: "non-HTTP response")
        }
        guard (200..<300).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? ""
            throw SiloWireHTTPError.badStatus(code: http.statusCode, body: String(text.prefix(500)))
        }
        return (data, http.url)
    }

    private static func makeURL(serverURL: String, path: String, query: [String: String]) throws -> URL {
        let trimmed = serverURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard var components = URLComponents(string: trimmed + path) else {
            throw SiloWireHTTPError.invalidURL(trimmed + path)
        }
        if !query.isEmpty {
            components.queryItems = query
                .sorted { $0.key < $1.key }
                .map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = components.url else {
            throw SiloWireHTTPError.invalidURL(trimmed + path)
        }
        return url
    }
}

