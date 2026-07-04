import Foundation

struct Segment {
    var copy: [String: String] = [:]
    var wires: [String: String] = [:]
    var routeURL: String?
    var routeMode: String?
    var cold: Bool = true
    var taped: Bool = false
    var refreshed: Bool = false
    var dingGranted: Bool = false
    var dingBarred: Bool = false
    var dingAt: Date?

    var hasCopy: Bool {
        !copy.isEmpty
    }

    var organicDead: Bool {
        (copy["af_status"] ?? "").caseInsensitiveCompare("Organic") == .orderedSame
    }

    var dingDue: Bool {
        guard !dingGranted && !dingBarred else { return false }
        if let at = dingAt {
            return Date().timeIntervalSince(at) / 86_400 >= 3
        }
        return true
    }

    func tape() -> Tape {
        Tape(
            copy: copy,
            wires: wires,
            routeURL: routeURL,
            routeMode: routeMode,
            cold: cold,
            refreshed: refreshed,
            dingGranted: dingGranted,
            dingBarred: dingBarred,
            dingAt: dingAt
        )
    }
}

struct Tape: Codable {
    var copy: [String: String]
    var wires: [String: String]
    var routeURL: String?
    var routeMode: String?
    var cold: Bool
    var refreshed: Bool
    var dingGranted: Bool
    var dingBarred: Bool
    var dingAt: Date?

    func reseat() -> Segment {
        var segment = Segment()
        segment.copy = copy
        segment.wires = wires
        segment.routeURL = routeURL
        segment.routeMode = routeMode
        segment.cold = cold
        segment.refreshed = refreshed
        segment.dingGranted = dingGranted
        segment.dingBarred = dingBarred
        segment.dingAt = dingAt
        return segment
    }
}

enum Signal {
    case silence
    case ding
    case live
    case dark
}

enum Cue {
    case hush
    case slate(String)
    case snow
}
