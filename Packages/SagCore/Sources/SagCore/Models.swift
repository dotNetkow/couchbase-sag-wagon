import Foundation

/// How safe it is to keep riding after the problem a guide covers.
public enum Rideability: String, Codable, Sendable, CaseIterable {
    case rideOn = "ride_on"
    case rideEasy = "ride_easy"
    case doNotRide = "do_not_ride"

    /// The label riders see (S3). Text, never color alone.
    public var label: String {
        switch self {
        case .rideOn: return "Ride on"
        case .rideEasy: return "Ride easy to the next stop"
        case .doNotRide: return "Do not ride"
        }
    }
}

/// A repair guide, as stored in `sag.guides` and bundled in `guides.json`.
public struct Guide: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var title: String
    public var summary: String
    public var phrases: [String]
    public var steps: [String]
    public var tools: [String]
    public var requiredParts: [String]
    public var minutes: Int
    public var rideability: Rideability
    public var contentVersion: Int

    enum CodingKeys: String, CodingKey {
        case id = "_id", title, summary, phrases, steps, tools, requiredParts, minutes, rideability, contentVersion
    }

    public init(id: String, title: String, summary: String, phrases: [String], steps: [String],
                tools: [String], requiredParts: [String], minutes: Int, rideability: Rideability,
                contentVersion: Int) {
        self.id = id; self.title = title; self.summary = summary; self.phrases = phrases
        self.steps = steps; self.tools = tools; self.requiredParts = requiredParts
        self.minutes = minutes; self.rideability = rideability; self.contentVersion = contentVersion
    }

    /// "guide::chain-drop-inner" -> "chain-drop-inner"
    public var slug: String { id.hasPrefix("guide::") ? String(id.dropFirst(7)) : id }
}

public enum RequestIntent: String, Codable, Sendable {
    case needsHelp = "needs_help"
    case rollingAgain = "rolling_again"
}

public struct GeoFix: Codable, Sendable, Equatable {
    public var lat: Double
    public var lon: Double
    public var accuracyM: Double
    public var capturedAt: Date

    public init(lat: Double, lon: Double, accuracyM: Double, capturedAt: Date) {
        self.lat = lat; self.lon = lon; self.accuracyM = accuracyM; self.capturedAt = capturedAt
    }
}

/// A rider's request for help. Written only by the rider (section 6).
public struct SagRequest: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var riderId: String
    public var riderName: String
    public var bib: String
    public var intent: RequestIntent
    public var note: String
    public var guideId: String?
    public var location: GeoFix?
    public var mile: Double?
    public var createdAt: Date
    public var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id = "_id", riderId, riderName, bib, intent, note, guideId, location, mile, createdAt, updatedAt
    }

    public init(id: String, riderId: String, riderName: String, bib: String, intent: RequestIntent,
                note: String, guideId: String?, location: GeoFix?, mile: Double?,
                createdAt: Date, updatedAt: Date) {
        self.id = id; self.riderId = riderId; self.riderName = riderName; self.bib = bib
        self.intent = intent; self.note = note; self.guideId = guideId; self.location = location
        self.mile = mile; self.createdAt = createdAt; self.updatedAt = updatedAt
    }

    /// "request::<uuid>" -> "dispatch::<uuid>"
    public var dispatchId: String { Self.dispatchId(forRequestId: id) }

    public static func dispatchId(forRequestId requestId: String) -> String {
        let uuid = requestId.hasPrefix("request::") ? String(requestId.dropFirst(9)) : requestId
        return "dispatch::" + uuid
    }
}

public enum DispatchState: String, Codable, Sendable, CaseIterable {
    case received
    case enRoute = "en_route"
    case arrived
    case closed
}

/// The SAG team's side of a request. Written only by the `sag` role.
public struct Dispatch: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var requestId: String
    public var riderId: String
    public var state: DispatchState
    public var driverName: String?
    public var etaMinutes: Int?
    public var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id = "_id", requestId, riderId, state, driverName, etaMinutes, updatedAt
    }

    public init(id: String, requestId: String, riderId: String, state: DispatchState,
                driverName: String?, etaMinutes: Int?, updatedAt: Date) {
        self.id = id; self.requestId = requestId; self.riderId = riderId; self.state = state
        self.driverName = driverName; self.etaMinutes = etaMinutes; self.updatedAt = updatedAt
    }
}

public extension JSONDecoder {
    /// ISO 8601 dates, as stored in the documents.
    static var sag: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { decoder in
            let s = try decoder.singleValueContainer().decode(String.self)
            if let date = SagDate.parse(s) { return date }
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Bad date \(s)"))
        }
        return d
    }
}

public extension JSONEncoder {
    static var sag: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .custom { date, encoder in
            var c = encoder.singleValueContainer()
            try c.encode(SagDate.format(date))
        }
        e.outputFormatting = [.sortedKeys]
        return e
    }
}

public enum SagDate {
    public static func format(_ date: Date) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f.string(from: date)
    }

    public static func parse(_ s: String) -> Date? {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        if let d = f.date(from: s) { return d }
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.date(from: s)
    }
}
