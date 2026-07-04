import Foundation

final class Booth {
    let rack: Rack
    let wire: Wire
    let uplink: Uplink
    let ding: Ding

    init(rack: Rack, wire: Wire, uplink: Uplink, ding: Ding) {
        self.rack = rack
        self.wire = wire
        self.uplink = uplink
        self.ding = ding
    }

    static func wired() -> Booth {
        Booth(
            rack: TapeRack(),
            wire: NewsWire(),
            uplink: SatUplink(),
            ding: DeskDing()
        )
    }
}

@MainActor
final class Station {

    static let shared = Station()

    private var slots: [String: Any] = [:]

    private init() {}

    func mount<T>(_ instance: T, as type: T.Type) {
        slots[String(describing: type)] = instance
    }

    func cast<T>(_ type: T.Type) -> T {
        let key = String(describing: type)
        if let instance = slots[key] as? T {
            return instance
        }
        let built = rig(type)
        slots[key] = built
        return built
    }

    private func rig<T>(_ type: T.Type) -> T {
        switch String(describing: type) {
        case String(describing: Booth.self):
            return Booth.wired() as! T
        case String(describing: Studio.self):
            return Studio(booth: cast(Booth.self)) as! T
        default:
            fatalError("Station: no builder for \(type)")
        }
    }
}
