@MainActor
protocol EnclosingScrollViewFollower: AnyObject {
    var probe: EnclosingScrollViewProbeView? { get set }
    func probeWasLaidOut()
    func viewportDidChange()
}
