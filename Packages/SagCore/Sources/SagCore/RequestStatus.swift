import Foundation

/// The one status a rider sees (R4, section 5).
public enum RiderStatus: Equatable, Sendable {
    case savedNotSent
    case sentWaiting
    case received
    case enRoute(etaMinutes: Int?, updatedAt: Date)
    case arrived
    case cancelSavedNotSent
    case canceled
    case closed

    public var headline: String {
        switch self {
        case .savedNotSent: return "Saved on your phone. Not sent yet."
        case .sentWaiting: return "Sent. Waiting for the SAG team to confirm."
        case .received: return "SAG has your request."
        case .enRoute: return "Driver on the way."
        case .arrived: return "Driver has arrived."
        case .cancelSavedNotSent: return "Cancel saved. The SAG team does not know yet."
        case .canceled: return "Canceled. Have a good ride."
        case .closed: return "Request closed."
        }
    }

    /// True until a person on the SAG team has confirmed (R5): keep showing
    /// the other options (flag down a rider, call the SAG phone).
    public var showsFallbackOptions: Bool {
        switch self {
        case .savedNotSent, .sentWaiting: return true
        default: return false
        }
    }

    /// The request no longer needs anything from the SAG team.
    public var isFinished: Bool {
        switch self {
        case .canceled, .cancelSavedNotSent, .closed: return true
        default: return false
        }
    }

    /// R9: the rider may clear the message. Not while a cancel is unsent: the
    /// rider still needs to know that the SAG team doesn't.
    public var canClear: Bool {
        switch self {
        case .canceled, .closed: return true
        default: return false
        }
    }
}

/// Derives the rider's status from the rider's own request document and the
/// SAG team's dispatch document (section 5). Pure function: no I/O.
///
/// - Parameters:
///   - intent: the request's current `intent`.
///   - isPushed: whether the request's *current* revision has been confirmed
///     pushed by the replicator (never inferred from network reachability).
///   - dispatch: the SAG team's dispatch document, if one has been pulled.
///
/// Precedence:
/// 1. "Rolling again" overrides every dispatch state.
/// 2. Otherwise the dispatch state, if there is one. A dispatch document
///    proves the SAG team already has the request, so a later local edit
///    that is not pushed yet (such as a location update) does not downgrade
///    the status to "Not sent yet".
/// 3. Otherwise pushed or not pushed.
public func riderStatus(intent: RequestIntent, isPushed: Bool, dispatch: Dispatch?) -> RiderStatus {
    if intent == .rollingAgain {
        return isPushed ? .canceled : .cancelSavedNotSent
    }
    if let dispatch {
        switch dispatch.state {
        case .received: return .received
        case .enRoute: return .enRoute(etaMinutes: dispatch.etaMinutes, updatedAt: dispatch.updatedAt)
        case .arrived: return .arrived
        case .closed: return .closed
        }
    }
    return isPushed ? .sentWaiting : .savedNotSent
}

/// A request is open (R7) until the rider cancels it or the SAG team closes it.
public func isRequestOpen(intent: RequestIntent, dispatch: Dispatch?) -> Bool {
    intent == .needsHelp && dispatch?.state != .closed
}
