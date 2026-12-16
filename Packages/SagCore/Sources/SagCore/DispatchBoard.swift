import Foundation

/// One row on the SAG dispatch screen (D1 to D4).
public struct DispatchRow: Equatable, Sendable, Identifiable {
    public enum Kind: Equatable, Sendable {
        /// The rider is rolling again: tell the driver to stand down (D4).
        case standDown
        /// The rider still needs help. `nextAction` is the next step in D3 order.
        case needsHelp(nextAction: DispatchAction)
    }

    public var id: String { request.id }
    public var request: SagRequest
    public var dispatch: Dispatch?
    public var kind: Kind
}

/// D3 actions, in the order the SAG team takes them.
public enum DispatchAction: String, Sendable, CaseIterable {
    case confirmReceived
    case driverOnTheWay
    case arrived
    case close

    public var title: String {
        switch self {
        case .confirmReceived: return "Confirm received"
        case .driverOnTheWay: return "Driver on the way"
        case .arrived: return "Arrived"
        case .close: return "Close"
        }
    }

    /// The dispatch state this action writes.
    public var resultingState: DispatchState {
        switch self {
        case .confirmReceived: return .received
        case .driverOnTheWay: return .enRoute
        case .arrived: return .arrived
        case .close: return .closed
        }
    }

    public static func next(after state: DispatchState?) -> DispatchAction {
        switch state {
        case nil: return .confirmReceived
        case .received: return .driverOnTheWay
        case .enRoute: return .arrived
        case .arrived, .closed: return .close
        }
    }
}

/// Builds the dispatch list: stand-down rows first (D4), then open requests,
/// longest wait first. Closed requests are left out.
public func dispatchBoard(requests: [SagRequest], dispatches: [String: Dispatch]) -> [DispatchRow] {
    var standDown: [DispatchRow] = []
    var open: [DispatchRow] = []
    for request in requests {
        let dispatch = dispatches[request.dispatchId]
        if dispatch?.state == .closed { continue }
        switch request.intent {
        case .rollingAgain:
            standDown.append(DispatchRow(request: request, dispatch: dispatch, kind: .standDown))
        case .needsHelp:
            open.append(DispatchRow(request: request, dispatch: dispatch,
                                    kind: .needsHelp(nextAction: .next(after: dispatch?.state))))
        }
    }
    standDown.sort { $0.request.updatedAt > $1.request.updatedAt }
    open.sort { $0.request.createdAt < $1.request.createdAt }
    return standDown + open
}

/// "4 min ago, within 12 m" (D2). `isStale` is true past 10 minutes.
public struct FixDescription: Equatable, Sendable {
    public var text: String
    public var isStale: Bool
}

public func describeFix(_ fix: GeoFix?, now: Date) -> FixDescription {
    guard let fix else { return FixDescription(text: "No location yet", isStale: true) }
    let seconds = max(0, now.timeIntervalSince(fix.capturedAt))
    let minutes = Int(seconds / 60)
    let age: String
    if minutes < 1 { age = "Just now" }
    else if minutes < 60 { age = "\(minutes) min ago" }
    else { age = "\(minutes / 60) h \(minutes % 60) min ago" }
    let accuracy = "within \(Int(fix.accuracyM.rounded())) m"
    return FixDescription(text: "\(age), \(accuracy)", isStale: seconds > 10 * 60)
}

/// "12 min" wait time for D1.
public func describeWait(since date: Date, now: Date) -> String {
    let minutes = max(0, Int(now.timeIntervalSince(date) / 60))
    if minutes < 60 { return "\(minutes) min" }
    return "\(minutes / 60) h \(minutes % 60) min"
}
