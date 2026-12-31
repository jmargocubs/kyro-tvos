#if os(iOS)
import XCTest
@testable import Kyro

final class PhoneHeroEyebrowTests: XCTestCase {
    func testEndedSeriesReadsShowStatusWhenStatusIsEmpty() throws {
        let detail = try series(status: "", showStatus: "ended")
        XCTAssertEqual(PhoneHeroMetadata.eyebrow(from: detail), "Complete Series")
    }

    func testContinuingSeriesReadsShowStatus() throws {
        let detail = try series(status: nil, showStatus: "Returning Series")
        XCTAssertEqual(PhoneHeroMetadata.eyebrow(from: detail), "Continuing Series")
    }

    func testLegacyStatusStillWorksWithoutShowStatus() throws {
        let detail = try series(status: "ended", showStatus: nil)
        XCTAssertEqual(PhoneHeroMetadata.eyebrow(from: detail), "Complete Series")
    }

    func testUnknownStatusShowsNoEyebrow() throws {
        XCTAssertNil(PhoneHeroMetadata.eyebrow(from: try series(status: "", showStatus: "")))
    }

    private func series(status: String?, showStatus: String?) throws -> KyroItemDetail {
        KyroItemDetail(
            id: KyroItemID(rawValue: "series-tvdb-81189"),
            kind: .series,
            title: "Breaking Bad",
            status: status,
            showStatus: showStatus
        )
    }
}
#endif
