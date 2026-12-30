import Foundation
import XCTest
@testable import Kyro

/// Favorites / watchlist / similar reads now go through ``SiloCatalogTransport``
/// → ``MediaServerGate`` (clean-room OpenAPI client). These tests cover wire
/// decode + domain mapping for personal-list card JSON.
final class PersonalListsAPITests: XCTestCase {
    func testFavoritesWirePageMapsToKyroMediaItems() throws {
        let json = Data(#"""
        {
          "items": [
            {
              "content_id": "movie:1",
              "type": "movie",
              "title": "One",
              "year": 2020,
              "poster_url": "https://example.com/p.jpg",
              "user_state": { "played": false, "is_favorite": true, "in_watchlist": false },
              "overlay_summary": { "resolution": "4K", "hdr": "HDR10" },
              "rating_imdb": 7.5
            },
            {
              "content_id": "series:2",
              "type": "series",
              "title": "Two",
              "user_state": { "played": true, "is_favorite": true, "in_watchlist": true }
            }
          ],
          "page": { "has_more": false }
        }
        """#.utf8)

        let page = try JSONDecoder().decode(SiloWireCatalogItemPage.self, from: json)
        let items = page.items.map(SiloDomainMapping.item(from:))

        XCTAssertEqual(items.map(\.id.rawValue), ["movie:1", "series:2"])
        XCTAssertEqual(items[0].kind, .movie)
        XCTAssertEqual(items[0].title, "One")
        XCTAssertEqual(items[0].year, 2020)
        XCTAssertTrue(items[0].isFavorite)
        XCTAssertEqual(items[0].overlay?.resolution, "4K")
        XCTAssertEqual(items[0].ratingImdb, 7.5)
        XCTAssertEqual(items[1].kind, .series)
        XCTAssertTrue(items[1].played)
        XCTAssertTrue(items[1].inWatchlist)
    }

    func testSimilarWirePageMapsPosters() throws {
        let json = Data(#"""
        {
          "items": [
            {
              "content_id": "movie:alike",
              "type": "movie",
              "title": "Alike",
              "poster_url": "https://example.com/alike.jpg",
              "poster_thumbhash": "abc",
              "year": 1999
            }
          ],
          "page": { "has_more": false }
        }
        """#.utf8)

        let page = try JSONDecoder().decode(SiloWireCatalogItemPage.self, from: json)
        let item = SiloDomainMapping.item(from: page.items[0])
        XCTAssertEqual(item.id.rawValue, "movie:alike")
        XCTAssertEqual(item.posterURL?.absoluteString, "https://example.com/alike.jpg")
        XCTAssertEqual(item.posterThumbhash, "abc")
        XCTAssertEqual(item.year, 1999)
    }
}
