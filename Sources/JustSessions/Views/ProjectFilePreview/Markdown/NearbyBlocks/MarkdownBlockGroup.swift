import CoreGraphics
import Observation

@MainActor
@Observable
final class MarkdownBlockGroup {
    nonisolated static let blockCount = 24

    private(set) var isBuilt = false

    nonisolated static func index(ofBlock blockIndex: Int) -> Int { blockIndex / blockCount }

    nonisolated static func count(ofBlocks blockCount: Int) -> Int { (blockCount + Self.blockCount - 1) / Self.blockCount }

    nonisolated static func blockIndices(inGroup groupIndex: Int, ofBlocks blockCount: Int) -> Range<Int> {
        let start = groupIndex * Self.blockCount
        return min(start, blockCount)..<min(start + Self.blockCount, blockCount)
    }

    func build() {
        if !isBuilt { isBuilt = true }
    }
}
