import AppKit
import Testing

@MainActor
enum TextViewMeasurement {
    static let runCount = 5

    static func makeTextView() throws -> NSTextView {
        let scrollView = NSTextView.scrollableTextView()
        scrollView.frame = NSRect(x: 0, y: 0, width: 600, height: 800)
        return try #require(scrollView.documentView as? NSTextView)
    }

    static func median(_ work: () throws -> Void) rethrows -> Duration {
        var times: [Duration] = []
        for _ in 0..<runCount {
            let start = ContinuousClock.now
            try work()
            times.append(ContinuousClock.now - start)
        }
        return times.sorted()[times.count / 2]
    }
}
