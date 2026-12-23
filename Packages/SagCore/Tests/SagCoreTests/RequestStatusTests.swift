import XCTest
@testable import SagCore

/// One test per row of the table in REQUIREMENTS.md section 5.
final class RequestStatusTests: XCTestCase {
    let t = Date(timeIntervalSince1970: 1_797_350_000)

    func dispatch(_ state: DispatchState, eta: Int? = nil) -> Dispatch {
        Dispatch(id: "dispatch::1", requestId: "request::1", riderId: "rider1", state: state,
                 driverName: "Sam", etaMinutes: eta, updatedAt: t)
    }

    // Row 1: Request saved, not yet pushed
    func testSavedNotPushed() {
        let s = riderStatus(intent: .needsHelp, isPushed: false, dispatch: nil)
        XCTAssertEqual(s, .savedNotSent)
        XCTAssertEqual(s.headline, "Saved on your phone. Not sent yet.")
        XCTAssertTrue(s.showsFallbackOptions)
    }

    // Row 2: Pushed, no dispatch document
    func testPushedNoDispatch() {
        let s = riderStatus(intent: .needsHelp, isPushed: true, dispatch: nil)
        XCTAssertEqual(s, .sentWaiting)
        XCTAssertEqual(s.headline, "Sent. Waiting for the SAG team to confirm.")
        XCTAssertTrue(s.showsFallbackOptions)
    }

    // Row 3: Dispatch state is received
    func testReceived() {
        let s = riderStatus(intent: .needsHelp, isPushed: true, dispatch: dispatch(.received))
        XCTAssertEqual(s, .received)
        XCTAssertEqual(s.headline, "SAG has your request.")
        XCTAssertFalse(s.showsFallbackOptions)
    }

    // Row 4: Dispatch state is en_route, with ETA and time of last update
    func testEnRoute() {
        let s = riderStatus(intent: .needsHelp, isPushed: true, dispatch: dispatch(.enRoute, eta: 12))
        XCTAssertEqual(s, .enRoute(etaMinutes: 12, updatedAt: t))
        XCTAssertEqual(s.headline, "Driver on the way.")
    }

    // Row 5: Dispatch state is arrived
    func testArrived() {
        let s = riderStatus(intent: .needsHelp, isPushed: true, dispatch: dispatch(.arrived))
        XCTAssertEqual(s, .arrived)
        XCTAssertEqual(s.headline, "Driver has arrived.")
    }

    // Row 6: Rolling again, not yet pushed
    func testRollingNotPushed() {
        let s = riderStatus(intent: .rollingAgain, isPushed: false, dispatch: nil)
        XCTAssertEqual(s, .cancelSavedNotSent)
        XCTAssertEqual(s.headline, "Cancel saved. The SAG team does not know yet.")
    }

    // Row 7: Rolling again, pushed
    func testRollingPushed() {
        let s = riderStatus(intent: .rollingAgain, isPushed: true, dispatch: nil)
        XCTAssertEqual(s, .canceled)
        XCTAssertEqual(s.headline, "Canceled. Have a good ride.")
    }

    // Row 8: Dispatch state is closed
    func testClosed() {
        let s = riderStatus(intent: .needsHelp, isPushed: true, dispatch: dispatch(.closed))
        XCTAssertEqual(s, .closed)
        XCTAssertEqual(s.headline, "Request closed.")
    }

    // Rule: "Rolling again" overrides every dispatch state.
    func testRollingOverridesEveryDispatchState() {
        for state in DispatchState.allCases {
            XCTAssertEqual(riderStatus(intent: .rollingAgain, isPushed: false, dispatch: dispatch(state)),
                           .cancelSavedNotSent, "\(state)")
            XCTAssertEqual(riderStatus(intent: .rollingAgain, isPushed: true, dispatch: dispatch(state)),
                           .canceled, "\(state)")
        }
    }

    // Decision D-007: an unpushed location update does not downgrade a confirmed request.
    func testUnpushedEditKeepsDispatchStatus() {
        XCTAssertEqual(riderStatus(intent: .needsHelp, isPushed: false, dispatch: dispatch(.received)), .received)
    }

    // R9: only a finished request that the SAG team knows about can be cleared.
    func testCanClear() {
        XCTAssertTrue(RiderStatus.canceled.canClear)
        XCTAssertTrue(RiderStatus.closed.canClear)
        for s: RiderStatus in [.savedNotSent, .sentWaiting, .received, .arrived, .cancelSavedNotSent,
                               .enRoute(etaMinutes: nil, updatedAt: Date())] {
            XCTAssertFalse(s.canClear, "\(s)")
        }
    }

    func testOpenRequest() {
        XCTAssertTrue(isRequestOpen(intent: .needsHelp, dispatch: nil))
        XCTAssertTrue(isRequestOpen(intent: .needsHelp, dispatch: dispatch(.enRoute)))
        XCTAssertFalse(isRequestOpen(intent: .needsHelp, dispatch: dispatch(.closed)))
        XCTAssertFalse(isRequestOpen(intent: .rollingAgain, dispatch: nil))
    }
}
