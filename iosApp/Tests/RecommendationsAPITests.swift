import Foundation
import XCTest
@testable import Kyro

/// Similar cards and Discover rows go through ``SiloCatalogTransport`` /
/// ``MediaServerGate``.
final class RecommendationsAPITests: XCTestCase {
    private var stub = APIv2TestStub()

    override func setUp() {
        super.setUp()
        stub = APIv2TestStub()
    }

    override func tearDown() {
        SiloWireHTTP.sessionOverride = nil
        super.tearDown()
    }

    private func catalog() async throws -> SiloCatalogTransport {
        let name = "RecommendationsAPITests.\(UUID().uuidString)"
        let suite = try XCTUnwrap(UserDefaults(suiteName: name))
        let session = stub.makeSession()
        SiloWireHTTP.sessionOverride = session
        addTeardownBlock {
            SiloWireHTTP.sessionOverride = nil
            UserDefaults().removePersistentDomain(forName: name)
        }
        let tokens = TokenStore(keychain: SharedKeychain(service: name, accessGroup: nil),
            defaults: SharedDefaults(suite: suite, standard: suite))
        await tokens.switchActiveServer(serverId: "recs-test")
        await tokens.setServerUrl("https://recs.example")
        _ = await tokens.saveTokens(accessToken: "access", refreshToken: "refresh")
        await tokens.setProfileId("profile-one")
        return SiloCatalogTransport(tokens: tokens)
    }

    func testSimilarWireMapsRankedCards() throws {
        let json = Data(#"""
        {
          "items": [
            {
              "content_id": "movie:ronin",
              "type": "movie",
              "title": "Ronin",
              "year": 1998,
              "poster_thumbhash": "abc"
            },
            {
              "content_id": "movie:thief",
              "type": "movie",
              "title": "Thief"
            }
          ],
          "page": { "has_more": false }
        }
        """#.utf8)

        let page = try JSONDecoder().decode(SiloWireCatalogItemPage.self, from: json)
        let cards = page.items.map(SiloDomainMapping.item(from:))
        XCTAssertEqual(cards.map(\.id.rawValue), ["movie:ronin", "movie:thief"])
        XCTAssertEqual(cards.first?.year, 1998)
        XCTAssertEqual(cards.first?.posterThumbhash, "abc")
    }

    func testDiscoverMapsRowTitlesIntoSections() async throws {
        let catalog = try await catalog()
        stub.reply(path: "/api/v2/recommendations/discover", 200,
            #"{"items":[{"type":"cluster","kind":"cluster","key":"0","title":"Because you enjoy Crime","items":[{"content_id":"movie:heat","type":"movie","title":"Heat"}]},{"type":"popular","title":"Popular","items":[]}]}"#)

        let response = try await catalog.recommendationsDiscover()

        XCTAssertEqual(stub.requests.count, 1)
        let request = try XCTUnwrap(stub.requests.first)
        XCTAssertEqual(request.method, "GET")
        XCTAssertEqual(request.header("x-profile-id"), "profile-one")
        XCTAssertEqual(response.sections.map(\.id), ["discover_0_cluster", "discover_1_popular"])
        XCTAssertEqual(response.sections.map(\.title), ["Because you enjoy Crime", "Popular"])
        XCTAssertEqual(response.sections.first?.items.map(\.contentId), ["movie:heat"])
    }

    func testDiscoverFailuresSurfaceInsteadOfAnEmptyTab() async throws {
        let catalog = try await catalog()
        stub.sequence([
            // The v1 body shape no longer decodes.
            .json(200, #"{"rows":[{"type":"popular","label":"Popular","items":[]}]}"#),
            .json(403, #"{"type":"https://siloserver.org/docs/api/v2/problems/profile_verification_required","title":"Profile verification required","status":403,"detail":"Verify the profile."}"#),
        ])

        do {
            _ = try await catalog.recommendationsDiscover()
            XCTFail("A malformed body must not become an empty Discover tab")
        } catch {
            XCTAssertEqual(StartupContentPrefetcher.prefetchFailureReason(error), "decode_failed")
        }
        do {
            _ = try await catalog.recommendationsDiscover()
            XCTFail("A problem must not become an empty Discover tab")
        } catch {
            XCTAssertTrue(StartupContentPrefetcher.indicatesInvalidProfile(error))
        }
    }
}
