import Foundation
import Combine
import AppsFlyerLib

@MainActor
final class Studio {

    private let booth: Booth
    private var segment: Segment
    private var racked = false
    private var aired = false
    private var onAir = false

    private let signalSubject = PassthroughSubject<Signal, Never>()
    var signalStream: AnyPublisher<Signal, Never> {
        signalSubject.eraseToAnyPublisher()
    }


    init(booth: Booth) {
        self.booth = booth
        self.segment = Segment()
    }

    func ensureRacked() {
        guard !racked else { return }
        racked = true
        segment = booth.rack.recall()
    }

    func takeCopy(_ data: [String: Any]) {
        ensureRacked()
        for (key, value) in data { segment.copy[key] = "\(value)" }
    }

    func takeWires(_ data: [String: Any]) {
        ensureRacked()
        for (key, value) in data { segment.wires[key] = "\(value)" }
    }

    func acceptDing(then hush: @escaping () -> Void) {
        Task { [weak self] in
            guard let self = self else { return }
            let granted = await self.booth.ding.chime()
            let now = Date()
            self.segment.dingGranted = granted
            self.segment.dingBarred = !granted
            self.segment.dingAt = now
            self.booth.rack.record(self.segment.tape())
            self.signalSubject.send(.live)
            hush()
        }
    }

    func skipDing() {
        ensureRacked()
        segment.dingAt = Date()
        booth.rack.record(segment.tape())
        signalSubject.send(.live)
    }

    func reportDark() -> Bool {
        ensureRacked()
        return seal()
    }

    private func produce(into continuation: AsyncStream<Cue>.Continuation) async {
        if let stash = pushStash() {
            continuation.yield(.slate(stash))
            continuation.finish()
            return
        }

        guard segment.hasCopy else {
            continuation.yield(.hush)
            continuation.finish()
            return
        }

        await refresh()

        do {
            let url = try await booth.uplink.beam(load: segment.copy.mapValues { $0 as Any })
            continuation.yield(.slate(url))
        } catch {
            continuation.yield(.snow)
        }
        continuation.finish()
    }
    
    func broadcast() async {
        ensureRacked()
        guard !aired, !onAir else { return }
        onAir = true
        defer { onAir = false }

        let feed = AsyncStream<Cue> { continuation in
            Task { @MainActor [weak self] in
                guard let self = self else { continuation.finish(); return }
                await self.produce(into: continuation)
            }
        }

        for await cue in feed {
            switch cue {
            case .hush:
                emitRest(.silence)
            case .slate(let url):
                emitSettle(cut(url))
            case .snow:
                emitSettle(.dark)
            }
        }
    }

    private func pushStash() -> String? {
        let stash = UserDefaults.standard.string(forKey: BandKey.pushURL)
        return (stash?.isEmpty == false) ? stash : nil
    }

    private func emitSettle(_ signal: Signal) {
        if seal() {
            signalSubject.send(signal)
        }
    }

    private func emitRest(_ signal: Signal) {
        signalSubject.send(signal)
    }

    @discardableResult
    private func seal() -> Bool {
        guard !aired else { return false }
        aired = true
        return true
    }
}


extension Studio {
    
    func refresh() async {
        guard segment.organicDead, segment.cold, !segment.refreshed else { return }

        segment.refreshed = true
        booth.rack.record(segment.tape())

        try? await Task.sleep(nanoseconds: 5_000_000_000)

        guard !segment.taped else { return }

        let deviceID = AppsFlyerLib.shared().getAppsFlyerUID()
        do {
            let polled = try await booth.wire.poll(deviceID: deviceID).mapValues { "\($0)" }
            guard !polled.isEmpty else { return }

            var spliced = polled
            for (key, value) in segment.wires where spliced[key] == nil {
                spliced[key] = value
            }
            segment.copy = spliced
            booth.rack.record(segment.tape())
        } catch {
        }
    }
    
    func cut(_ url: String) -> Signal {
        let needsDing = segment.dingDue

        segment.routeURL = url
        segment.routeMode = "Active"
        segment.cold = false
        segment.taped = true

        booth.rack.record(segment.tape())
        booth.rack.brandRoute(url: url, mode: "Active")
        booth.rack.raisePrimedFlag()
        UserDefaults.standard.removeObject(forKey: BandKey.pushURL)

        return needsDing ? .ding : .live
    }
    
}
