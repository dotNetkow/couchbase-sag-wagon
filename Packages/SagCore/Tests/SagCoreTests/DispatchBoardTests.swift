import XCTest
@testable import SagCore

final class DispatchBoardTests: XCTestCase {
    let t0 = Date(timeIntervalSince1970: 1_797_350_000)

    func request(_ id: String, intent: RequestIntent, created: TimeInterval, updated: TimeInterval? = nil) -> SagRequest {
        SagRequest(id: "request::\(id)", riderId: "rider\(id)", riderName: "R\(id)", bib: id, intent: intent,
                   note: "", guideId: nil, location: nil, mile: nil,
                   createdAt: t0.addingTimeInterval(created), updatedAt: t0.addingTimeInterval(updated ?? created))
    }

    func testStandDownFirstThenOldestOpen() {
        let reqs = [request("1", intent: .needsHelp, created: 100),
                    request("2", intent: .needsHelp, created: 0),
                    request("3", intent: .rollingAgain, created: 50, updated: 300)]
        let rows = dispatchBoard(requests: reqs, dispatches: [:])
        XCTAssertEqual(rows.map(\.request.id), ["request::3", "request::2", "request::1"])
        XCTAssertEqual(rows[0].kind, .standDown)
        XCTAssertEqual(rows[1].kind, .needsHelp(nextAction: .confirmReceived))
    }

    func testClosedHiddenAndNextAction() {
        let reqs = [request("1", intent: .needsHelp, created: 0), request("2", intent: .rollingAgain, created: 0)]
        let d1 = Dispatch(id: "dispatch::1", requestId: "request::1", riderId: "rider1", state: .enRoute,
                          driverName: nil, etaMinutes: 10, updatedAt: t0)
        let d2 = Dispatch(id: "dispatch::2", requestId: "request::2", riderId: "rider2", state: .closed,
                          driverName: nil, etaMinutes: nil, updatedAt: t0)
        let rows = dispatchBoard(requests: reqs, dispatches: [d1.id: d1, d2.id: d2])
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0].kind, .needsHelp(nextAction: .arrived))
    }

    func testActionOrder() {
        XCTAssertEqual(DispatchAction.next(after: nil), .confirmReceived)
        XCTAssertEqual(DispatchAction.next(after: .received), .driverOnTheWay)
        XCTAssertEqual(DispatchAction.next(after: .enRoute), .arrived)
        XCTAssertEqual(DispatchAction.next(after: .arrived), .close)
    }

    func testFixDescription() {
        let fix = GeoFix(lat: 0, lon: 0, accuracyM: 12.4, capturedAt: t0)
        XCTAssertEqual(describeFix(fix, now: t0.addingTimeInterval(4 * 60 + 10)),
                       FixDescription(text: "4 min ago, within 12 m", isStale: false))
        XCTAssertTrue(describeFix(fix, now: t0.addingTimeInterval(11 * 60)).isStale)
        XCTAssertTrue(describeFix(nil, now: t0).isStale)
    }

    func testDispatchId() {
        XCTAssertEqual(SagRequest.dispatchId(forRequestId: "request::abc"), "dispatch::abc")
    }
}
