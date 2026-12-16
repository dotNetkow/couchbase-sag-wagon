import XCTest
@testable import SagCore

final class SearchRankingTests: XCTestCase {
    func testGroupsByBestDistanceAndCutsOff() {
        let hits = [PhraseHit(guideId: "a", distance: 0.40), PhraseHit(guideId: "b", distance: 0.20),
                    PhraseHit(guideId: "a", distance: 0.10), PhraseHit(guideId: "c", distance: 0.50),
                    PhraseHit(guideId: "d", distance: 0.45), PhraseHit(guideId: "e", distance: 0.90)]
        let ranked = rankGuides(hits, config: SearchConfig(cutoff: 0.6))
        XCTAssertEqual(ranked.map(\.guideId), ["a", "b", "d"])
        XCTAssertEqual(ranked[0].distance, 0.10)
    }

    func testNoGoodMatch() {
        let hits = [PhraseHit(guideId: "a", distance: 0.8)]
        XCTAssertTrue(rankGuides(hits, config: SearchConfig(cutoff: 0.6)).isEmpty)
    }

    func testKeywordTerms() {
        XCTAssertEqual(keywordTerms(for: "chain keeps falling off when I shift down"),
                       ["chain", "falling", "shift", "down"])
        XCTAssertTrue(keywordTerms(for: "I am in it").isEmpty)
    }

    func testMergeKeywordHitsPrefersMoreWords() {
        let chain = [PhraseHit(guideId: "a", distance: 1, text: "chain drops"),
                     PhraseHit(guideId: "b", distance: 2, text: "chain falls when shifting")]
        let shift = [PhraseHit(guideId: "b", distance: 1, text: "chain falls when shifting")]
        XCTAssertEqual(mergeKeywordHits([chain, shift]).map(\.guideId), ["b", "a"])
    }
}

final class InjuryCheckTests: XCTestCase {
    func testFlagsInjury() {
        XCTAssertTrue(InjuryCheck.suggestsInjury("I feel dizzy and stopped sweating"))
        XCTAssertTrue(InjuryCheck.suggestsInjury("crashed and my knee is bleeding"))
        XCTAssertTrue(InjuryCheck.suggestsInjury("Hit my head on the curb"))
        XCTAssertTrue(InjuryCheck.suggestsInjury("chest pain on the climb"))
    }

    func testIgnoresMechanical() {
        XCTAssertFalse(InjuryCheck.suggestsInjury("chain keeps falling off when I shift down"))
        XCTAssertFalse(InjuryCheck.suggestsInjury("back tire went soft"))
        XCTAssertFalse(InjuryCheck.suggestsInjury("wheel wobbles side to side"))
        XCTAssertFalse(InjuryCheck.suggestsInjury("thin line in the paint near the bottom of the frame"))
    }
}

final class RouteTests: XCTestCase {
    // A straight north-south line, ~69 miles per degree of latitude.
    let route = Route(name: "Test",
                      points: (0...100).map { RoutePoint(lat: 43.0 + Double($0) * 0.01, lon: -89.4) },
                      stops: [RestStop(number: 1, name: "A", mile: 10), RestStop(number: 2, name: "B", mile: 40)])

    func testMileMarkerBetweenStops() {
        let p = route.point(atMile: 25)
        let pos = route.describe(p)
        XCTAssertEqual(pos.mile ?? 0, 25, accuracy: 0.1)
        XCTAssertEqual(pos.text, "Mile 25.0, between stops 1 and 2")
    }

    func testOffRoute() {
        let p = RoutePoint(lat: 43.2, lon: -89.38) // ~1 mile east
        XCTAssertNil(route.describe(p).mile)
        XCTAssertTrue(route.describe(p).text.hasPrefix("Off route"))
    }

    func testBundledGPXParses() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("SagWagon/Resources/cheddar-crossing-100.gpx")
        let route = try XCTUnwrap(GPXParser.parse(try Data(contentsOf: url)))
        XCTAssertEqual(route.totalMiles, 100, accuracy: 1.5)
        XCTAssertEqual(route.stops.count, 5)
        let pos = route.describe(route.point(atMile: 62.4))
        XCTAssertEqual(pos.text, "Mile 62.4, between stops 3 and 4")
    }
}

final class GuideDataTests: XCTestCase {
    func testBundledGuidesAreValid() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("SagWagon/Resources/guides.json")
        let guides = try JSONDecoder.sag.decode([Guide].self, from: Data(contentsOf: url))
        XCTAssertEqual(guides.count, 40)
        XCTAssertEqual(Set(guides.map(\.id)).count, 40)
        for g in guides {
            XCTAssertLessThanOrEqual(g.steps.count, 8, g.id)
            XCTAssertGreaterThanOrEqual(g.phrases.count, 4, g.id)
            if g.rideability == .doNotRide {
                XCTAssertTrue(g.steps.joined(separator: " ").localizedCaseInsensitiveContains("SAG"), g.id)
            }
        }
    }
}
