import Foundation

public struct RoutePoint: Equatable, Sendable {
    public var lat: Double
    public var lon: Double
    public init(lat: Double, lon: Double) { self.lat = lat; self.lon = lon }
}

public struct RestStop: Equatable, Sendable {
    public var number: Int
    public var name: String
    public var mile: Double
}

/// A route with cumulative distance, built from a GPX track (section 9).
public struct Route: Sendable {
    public let name: String
    public let points: [RoutePoint]
    /// Cumulative miles at each point.
    public let miles: [Double]
    public let stops: [RestStop]

    public var totalMiles: Double { miles.last ?? 0 }

    public init(name: String, points: [RoutePoint], stops: [RestStop]) {
        self.name = name
        self.points = points
        var cumulative: [Double] = []
        var total = 0.0
        for (i, p) in points.enumerated() {
            if i > 0 { total += haversineMiles(points[i - 1], p) }
            cumulative.append(total)
        }
        self.miles = cumulative
        self.stops = stops.sorted { $0.mile < $1.mile }
    }

    /// The point `mile` miles along the route (used for Demo location).
    public func point(atMile mile: Double) -> RoutePoint {
        guard let first = points.first else { return RoutePoint(lat: 0, lon: 0) }
        if mile <= 0 { return first }
        for i in 1..<points.count where miles[i] >= mile {
            let segment = miles[i] - miles[i - 1]
            let t = segment > 0 ? (mile - miles[i - 1]) / segment : 0
            return RoutePoint(lat: points[i - 1].lat + (points[i].lat - points[i - 1].lat) * t,
                              lon: points[i - 1].lon + (points[i].lon - points[i - 1].lon) * t)
        }
        return points[points.count - 1]
    }

    /// Nearest position on the route: mile marker and distance off route.
    public func locate(_ p: RoutePoint) -> (mile: Double, offRouteMiles: Double) {
        guard points.count > 1 else { return (0, points.first.map { haversineMiles($0, p) } ?? 0) }
        var bestMile = 0.0
        var bestDistance = Double.infinity
        for i in 1..<points.count {
            let a = points[i - 1], b = points[i]
            // Project onto the segment in a local flat approximation, which is
            // accurate enough at the scale of one route segment.
            let k = cos(p.lat * .pi / 180)
            let ax = a.lon * k, ay = a.lat, bx = b.lon * k, by = b.lat, px = p.lon * k, py = p.lat
            let dx = bx - ax, dy = by - ay
            let len2 = dx * dx + dy * dy
            let t = len2 > 0 ? max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / len2)) : 0
            let proj = RoutePoint(lat: a.lat + (b.lat - a.lat) * t, lon: a.lon + (b.lon - a.lon) * t)
            let d = haversineMiles(proj, p)
            if d < bestDistance {
                bestDistance = d
                bestMile = miles[i - 1] + (miles[i] - miles[i - 1]) * t
            }
        }
        return (bestMile, bestDistance)
    }

    /// Where to send the driver. Both phones carry the same GPX, so the mile
    /// marker is enough. The raw fix is used only when there is no usable mile
    /// (the rider is off route).
    public func riderPoint(for request: SagRequest) -> RoutePoint? {
        // Miles are sent rounded to 0.1, so the finish can round up slightly.
        if let mile = request.mile, mile >= 0, mile <= totalMiles + 0.05 { return point(atMile: mile) }
        return request.location.map { RoutePoint(lat: $0.lat, lon: $0.lon) }
    }

    /// "Mile 62.4, between stops 3 and 4", or "Off route" with coordinates
    /// when more than half a mile away.
    public func describe(_ p: RoutePoint) -> RoutePosition {
        let (mile, off) = locate(p)
        if off > 0.5 {
            return RoutePosition(mile: nil,
                                 text: String(format: "Off route (%.5f, %.5f)", p.lat, p.lon))
        }
        let rounded = (mile * 10).rounded() / 10
        let before = stops.last { $0.mile <= mile }
        let after = stops.first { $0.mile > mile }
        let place: String
        switch (before, after) {
        case let (b?, a?): place = "between stops \(b.number) and \(a.number)"
        case (nil, let a?): place = "before stop \(a.number)"
        case (let b?, nil): place = "after stop \(b.number), heading to the finish"
        default: place = "on route"
        }
        return RoutePosition(mile: rounded, text: String(format: "Mile %.1f, %@", rounded, place))
    }
}

public struct RoutePosition: Equatable, Sendable {
    public var mile: Double?
    public var text: String
}

public func haversineMiles(_ a: RoutePoint, _ b: RoutePoint) -> Double {
    let r = 3958.7613
    let dLat = (b.lat - a.lat) * .pi / 180
    let dLon = (b.lon - a.lon) * .pi / 180
    let h = sin(dLat / 2) * sin(dLat / 2)
        + cos(a.lat * .pi / 180) * cos(b.lat * .pi / 180) * sin(dLon / 2) * sin(dLon / 2)
    return 2 * r * asin(min(1, sqrt(h)))
}

/// Minimal GPX reader: `<trkpt lat lon>` for the track and `<wpt>` with a
/// `<name>` like "Stop 3: Cheese Curd Corner" for rest stops.
public final class GPXParser: NSObject, XMLParserDelegate {
    private var points: [RoutePoint] = []
    private var waypoints: [(RoutePoint, String)] = []
    private var name = "Route"
    private var currentWpt: RoutePoint?
    private var text = ""
    private var inTrk = false

    public static func parse(_ data: Data) -> Route? {
        let delegate = GPXParser()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        guard parser.parse(), delegate.points.count > 1 else { return nil }
        let partial = Route(name: delegate.name, points: delegate.points, stops: [])
        var stops: [RestStop] = []
        for (p, label) in delegate.waypoints {
            // "Stop 3: Name"
            let parts = label.split(separator: ":", maxSplits: 1)
            let head = parts.first.map(String.init) ?? label
            let number = Int(head.filter(\.isNumber)) ?? (stops.count + 1)
            let title = parts.count > 1 ? parts[1].trimmingCharacters(in: .whitespaces) : label
            stops.append(RestStop(number: number, name: title, mile: partial.locate(p).mile))
        }
        return Route(name: delegate.name, points: delegate.points, stops: stops)
    }

    public func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                       qualifiedName qName: String?, attributes: [String: String] = [:]) {
        text = ""
        switch elementName {
        case "trk": inTrk = true
        case "trkpt":
            if let lat = attributes["lat"].flatMap(Double.init), let lon = attributes["lon"].flatMap(Double.init) {
                points.append(RoutePoint(lat: lat, lon: lon))
            }
        case "wpt":
            if let lat = attributes["lat"].flatMap(Double.init), let lon = attributes["lon"].flatMap(Double.init) {
                currentWpt = RoutePoint(lat: lat, lon: lon)
            }
        default: break
        }
    }

    public func parser(_ parser: XMLParser, foundCharacters string: String) { text += string }

    public func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?,
                       qualifiedName qName: String?) {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch elementName {
        case "name":
            if let w = currentWpt { waypoints.append((w, value)); currentWpt = nil }
            else if inTrk { name = value }
        case "wpt": currentWpt = nil
        case "trk": inTrk = false
        default: break
        }
    }
}
