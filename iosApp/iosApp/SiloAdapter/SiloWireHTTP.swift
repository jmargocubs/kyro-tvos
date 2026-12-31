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
    /// When true, always send `X-Profile-Id: ""` (account-scoped household
    /// routes such as `GET /api/v2/profiles`), while keeping any PIN proof.
    var clearProfileID: Bool = false
}

/// One HTTP answer from ``SiloWireHTTP`` including status and headers
/// (needed for collection editor `ETag` / `If-Match`).
struct SiloWireHTTPRawResponse: Sendable {
    let data: Data
    let statusCode: Int
    let url: URL?
    let headerFields: [AnyHashable: Any]

    func header(_ name: String) -> String? {
        for (key, value) in headerFields {
            guard let key = key as? String, key.caseInsensitiveCompare(name) == .orderedSame else { continue }
            if let string = value as? String { return string }
            if let values = value as? [String] { return values.first }
        }
        return nil
    }
}

enum SiloWireHTTP {
    private static let defaultSession: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        config.httpAdditionalHeaders = [
            "Accept": "application/json",
            "User-Agent": "KyroX-SiloAdapter/1",
        ]
        return URLSession(configuration: config)
    }()

    /// Test hook so stub `URLProtocol` sessions can drive the clean-room wire.
    nonisolated(unsafe) static var sessionOverride: URLSession?

    private static var session: URLSession { sessionOverride ?? defaultSession }

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        return decoder
    }()

    /// Decoder for OpenAPI documents that use snake_case keys, ISO-8601
    /// dates, and relative artwork URLs (Home / library / profile payloads).
    private static func sectionsDecoder(artworkServerURL: URL?) -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let str = try container.decode(String.self)
            if let date = isoFractional.date(from: str) { return date }
            if let date = isoWhole.date(from: str) { return date }
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unparseable ISO-8601 date: \(str)"
            )
        }
        if let artworkServerURL {
            decoder.userInfo[ArtworkURLResolver.serverURLKey] = artworkServerURL
        }
        return decoder
    }

    private static let isoFractional: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let isoWhole: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }()

    /// Snake_case encoder for collection create / patch bodies (OpenAPI).
    private static let collectionEncoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }()

    static func get<T: Decodable>(
        _ path: String,
        query: [String: String] = [:],
        session: SiloWireSession
    ) async throws -> T {
        try await request(method: "GET", path: path, queryItems: dictionaryQuery(query), body: nil as Data?, session: session)
    }

    /// `GET` with repeated query names (settings `keys` / `library_ids` / `series_ids`).
    static func get<T: Decodable>(
        _ path: String,
        queryItems: [URLQueryItem],
        session: SiloWireSession
    ) async throws -> T {
        try await request(method: "GET", path: path, queryItems: queryItems, body: nil as Data?, session: session)
    }

    /// `GET` that decodes Home/library shelves as clean-room wire sections
    /// with artwork resolution (OpenAPI `/api/v2/home/sections` shape).
    static func getHomeSectionsResponse(
        _ path: String,
        query: [String: String] = [:],
        session: SiloWireSession
    ) async throws -> SiloWireHomeSectionsResponse {
        let decoded: SiloWireHomeSectionsResponse = try await getArtworkDecoded(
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
            method: "GET", path: path, queryItems: dictionaryQuery(query), body: nil, session: session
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
            method: "POST", path: path, queryItems: dictionaryQuery(query), body: payload, session: session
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
        try await requestData(
            method: method, path: path, queryItems: dictionaryQuery(query), body: body, session: session
        )
    }

    /// Decode setting values / receipts with verbatim object keys (no snake_case).
    static func decodeSettingsWire<T: Decodable>(_ type: T.Type, data: Data) throws -> T {
        do {
            return try SettingsWireCoding.makeDecoder().decode(T.self, from: data)
        } catch {
            throw SiloWireHTTPError.decoding(error)
        }
    }

    static func encodeSettingsWire<Body: Encodable>(_ body: Body) throws -> Data {
        try SettingsWireCoding.makeEncoder().encode(body)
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
        return try await request(
            method: "POST", path: path, queryItems: dictionaryQuery(query), body: data, session: session
        )
    }

    /// Collection editor / profile mutation contract: one expected status,
    /// optional `If-Match`, problem documents mapped to ``APIv2Error``.
    static func collectionExchange(
        method: String,
        path: String,
        body: Data? = nil,
        ifMatch: String? = nil,
        expectedStatus: Int,
        session: SiloWireSession
    ) async throws -> SiloWireHTTPRawResponse {
        let raw = try await exchange(
            method: method, path: path, body: body, ifMatch: ifMatch, session: session
        )
        guard raw.statusCode == expectedStatus else {
            throw mapStatusFailure(raw)
        }
        return raw
    }

    /// Raw exchange that returns any HTTP status (PIN verify accepts 200 + 429).
    static func exchange(
        method: String,
        path: String,
        body: Data? = nil,
        ifMatch: String? = nil,
        query: [String: String] = [:],
        session: SiloWireSession
    ) async throws -> SiloWireHTTPRawResponse {
        try await exchange(
            method: method, path: path, body: body, ifMatch: ifMatch,
            queryItems: dictionaryQuery(query), session: session
        )
    }

    /// Exchange with repeated query names.
    static func exchange(
        method: String,
        path: String,
        body: Data? = nil,
        ifMatch: String? = nil,
        queryItems: [URLQueryItem],
        session: SiloWireSession
    ) async throws -> SiloWireHTTPRawResponse {
        var headers: [String: String] = [:]
        if let ifMatch { headers["If-Match"] = ifMatch }
        return try await perform(
            method: method, path: path, queryItems: queryItems, body: body,
            extraHeaders: headers, session: session, acceptAnyStatus: true
        )
    }

    static func encodeCollectionBody<Body: Encodable>(_ body: Body) throws -> Data {
        try collectionEncoder.encode(body)
    }

    /// Snake_case JSON body (profile create / patch, collection mutations).
    static func encodeSnakeCaseBody<Body: Encodable>(_ body: Body) throws -> Data {
        try collectionEncoder.encode(body)
    }

    static func mapStatusFailure(_ raw: SiloWireHTTPRawResponse) -> Error {
        if let problem = try? sectionsDecoder(artworkServerURL: nil)
            .decode(APIv2Problem.self, from: raw.data) {
            return APIv2Error.problem(problem)
        }
        return APIv2Error.httpStatus(raw.statusCode)
    }

    /// Strong entity tag from an editor read (`ETag` must be quoted).
    static func strongEntityTag(_ tag: String?) throws -> String {
        guard let tag, tag.count > 2, tag.first == "\"", tag.last == "\"",
              !tag.contains("\r"), !tag.contains("\n") else {
            throw APIv2Error.missingEntityTag
        }
        return tag
    }

    private static func requestNoContent(
        method: String,
        path: String,
        query: [String: String],
        body: Data?,
        session: SiloWireSession
    ) async throws {
        _ = try await perform(
            method: method, path: path, queryItems: dictionaryQuery(query), body: body,
            extraHeaders: [:], session: session, acceptAnyStatus: false
        )
    }

    private static func request<T: Decodable>(
        method: String,
        path: String,
        queryItems: [URLQueryItem],
        body: Data?,
        session: SiloWireSession
    ) async throws -> T {
        let (data, _) = try await requestData(
            method: method, path: path, queryItems: queryItems, body: body, session: session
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
        queryItems: [URLQueryItem],
        body: Data?,
        session: SiloWireSession
    ) async throws -> (Data, URL?) {
        let raw = try await perform(
            method: method, path: path, queryItems: queryItems, body: body,
            extraHeaders: [:], session: session, acceptAnyStatus: false
        )
        return (raw.data, raw.url)
    }

    private static func perform(
        method: String,
        path: String,
        queryItems: [URLQueryItem],
        body: Data?,
        extraHeaders: [String: String],
        session: SiloWireSession,
        acceptAnyStatus: Bool
    ) async throws -> SiloWireHTTPRawResponse {
        let url = try makeURL(serverURL: session.serverURL, path: path, queryItems: queryItems)
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        // Always send X-Profile-Id (empty when none / cleared), matching
        // APIv2Client householdResponse identity == nil → header "".
        if session.clearProfileID {
            request.setValue("", forHTTPHeaderField: "X-Profile-Id")
        } else if let profileID = session.profileID, !profileID.isEmpty {
            request.setValue(profileID, forHTTPHeaderField: "X-Profile-Id")
        } else {
            request.setValue("", forHTTPHeaderField: "X-Profile-Id")
        }
        if let profileToken = session.profileToken, !profileToken.isEmpty {
            request.setValue(profileToken, forHTTPHeaderField: "X-Profile-Token")
        }
        // Device / client family headers required for profile_device settings
        // and matching the public OpenAPI client contract.
        AppleDeviceIdentity.current.applyHeaders(to: &request)
        for (name, value) in extraHeaders {
            request.setValue(value, forHTTPHeaderField: name)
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
        if !acceptAnyStatus, !(200..<300).contains(http.statusCode) {
            let text = String(data: data, encoding: .utf8) ?? ""
            throw SiloWireHTTPError.badStatus(code: http.statusCode, body: String(text.prefix(500)))
        }
        return SiloWireHTTPRawResponse(
            data: data,
            statusCode: http.statusCode,
            url: http.url,
            headerFields: http.allHeaderFields
        )
    }

    private static func dictionaryQuery(_ query: [String: String]) -> [URLQueryItem] {
        query
            .sorted { $0.key < $1.key }
            .map { URLQueryItem(name: $0.key, value: $0.value) }
    }

    private static func makeURL(serverURL: String, path: String, queryItems: [URLQueryItem]) throws -> URL {
        let trimmed = serverURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard var components = URLComponents(string: trimmed + path) else {
            throw SiloWireHTTPError.invalidURL(trimmed + path)
        }
        if !queryItems.isEmpty {
            components.queryItems = queryItems
        }
        guard let url = components.url else {
            throw SiloWireHTTPError.invalidURL(trimmed + path)
        }
        return url
    }
}

