import Ownership_Test_Support
import Testing

enum `Ownership Tests` {}

extension `Ownership Tests` {
    @Suite
    struct `The Ownership namespace is available to clients` {
        @Test
        func `Ownership provides the package namespace`() {
            #expect(MemoryLayout<Ownership>.size == 0)
        }

        @Test(arguments: [[], [1], [1, 2, 3]])
        func `a borrow reads the value, and a strategy keeps the laws of draining and cloning`(value: [Int]) {
            #expect(Ownership.Laws.borrow(reads: Reading(elements: value)))
            #expect(Ownership.Laws.draining(Emptying.self, isFinalOn: value))
            #expect(Ownership.Laws.cloning(Emptying.self, preserves: value))
        }
    }
}

private struct Reading: Equatable, Ownership.Borrow.`Protocol` {
    let elements: [Int]
}

private enum Emptying: Ownership.Clone {
    static func drain(_ value: inout [Int]) {
        value.removeAll()
    }

    static func clone(_ value: borrowing [Int]) -> [Int] {
        copy value
    }
}
