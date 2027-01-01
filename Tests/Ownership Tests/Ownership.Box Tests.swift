import Ownership
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing

enum `Ownership.Box Tests` {}

extension `Ownership.Box Tests` {
    @Suite
    struct `Ownership boxes preserve value semantics through shared storage` {
    }
}

extension `Ownership.Box Tests`.`Ownership boxes preserve value semantics through shared storage` {
    @Suite struct `Ownership box construction mutation and cloning preserve stored values` {}

    @Suite struct `Mutating shared ownership boxes separates their values and storage identities` {}

    @Suite struct `Nested boxes and explicit cloning preserve independent value semantics` {}

    @Suite struct `Ownership boxes share noncopyable payloads and destroy them exactly once` {}
}

extension `Ownership.Box Tests`.`Ownership boxes preserve value semantics through shared storage`.`Ownership box construction mutation and cloning preserve stored values` {
    @Test
    func `init(_:) stores the value`() {
        let box = Ownership.Box<Int>(42)
        #expect(box.value == 42)
    }

    @Test
    func `value _modify mutates through exclusive access`() {
        var box = Ownership.Box<Int>(10)
        box.value += 1
        #expect(box.value == 11)
    }

    @Test
    func `clone() produces an independent cell`() {
        let original = Ownership.Box<Int>(7)
        var copy = original.clone()
        copy.value = 99
        #expect(original.value == 7)
        #expect(copy.value == 99)
    }

    @Test
    func `isUnique is true for an unshared cell`() {
        var box = Ownership.Box<Int>(1)
        let unique = box.isUnique
        #expect(unique)
    }

    @Test
    func `sharing makes the cell non-unique until mutation restores it`() {
        var a = Ownership.Box<[Int]>([1, 2, 3])
        var b = a
        let sharedA = a.isUnique
        #expect(!sharedA)
        b.value.append(4)
        let uniqueA = a.isUnique
        let uniqueB = b.isUnique
        #expect(uniqueA)
        #expect(uniqueB)
    }
}

extension `Ownership.Box Tests`.`Ownership boxes preserve value semantics through shared storage`.`Mutating shared ownership boxes separates their values and storage identities` {
    @Test
    func `shared cell CoW — mutation on copy leaves original untouched`() {
        let a = Ownership.Box<[Int]>([1, 2, 3])
        var b = a
        b.value.append(4)
        #expect(a.value == [1, 2, 3])
        #expect(b.value == [1, 2, 3, 4])
    }

    @Test
    func `cloning an unshared cell produces a distinct cell`() {
        let a = Ownership.Box<String>("payload")
        var b = a.clone()
        b.value = "mutated"
        #expect(a.value == "payload")
        #expect(b.value == "mutated")
    }

    @Test
    func `Mutating either shared box leaves the other stored value unchanged`() {
        var a = Ownership.Box<Int>(0)
        var b = a
        a.value = 5
        #expect(a.value == 5)
        #expect(b.value == 0)
        b.value = 9
        #expect(a.value == 5)
        #expect(b.value == 9)
    }

    @Test
    func `backing identity diverges on copy-on-write`() {
        let a = Ownership.Box<[Int]>([1])
        let identityA = a.identity
        var b = a
        #expect(b.identity == identityA)
        b.value.append(2)
        #expect(b.identity != identityA)
        #expect(a.identity == identityA)
    }
}

extension `Ownership.Box Tests`.`Ownership boxes preserve value semantics through shared storage`.`Nested boxes and explicit cloning preserve independent value semantics` {
    @Test
    func `struct Value round-trips through CoW`() {
        struct Pair: Equatable {
            var a: Int
            var b: Int
        }
        let x = Ownership.Box<Pair>(Pair(a: 1, b: 2))
        var y = x
        y.value.a = 99
        #expect(x.value == Pair(a: 1, b: 2))
        #expect(y.value == Pair(a: 99, b: 2))
    }

    @Test
    func `nested Box preserves value semantics at both levels`() {
        let outer = Ownership.Box<Ownership.Box<Int>>(Ownership.Box<Int>(1))
        var sibling = outer
        sibling.value.value = 42
        #expect(outer.value.value == 1)
        #expect(sibling.value.value == 42)
    }

    @Test
    func `clone() of a shared cell detaches without a prior mutation`() {
        let a = Ownership.Box<Int>(8)
        let _ = a
        let b = a.clone()
        #expect(a.value == 8)
        #expect(b.value == 8)
    }

    @Test
    func `explicit clone witness drives copy-on-write through the gate`() {
        let a = Ownership.Box<Cell>(Cell(1), strategy: Cell.Strategy.self)
        var b = a
        b.unshare()
        b.value.n = 99
        #expect(a.value.n == 1)
        #expect(b.value.n == 99)
    }

    @Test
    func `unguarded mutates in place after the gate`() {
        var a = Ownership.Box<[Int]>([1, 2])
        let copied = a.unshare()
        #expect(!copied)
        unsafe a.unguarded.append(3)
        #expect(a.value == [1, 2, 3])
        let shared = a
        let count = unsafe shared.unguarded.count
        #expect(count == 3)
    }
}

extension `Ownership.Box Tests`.`Ownership boxes preserve value semantics through shared storage`.`Ownership boxes share noncopyable payloads and destroy them exactly once` {
    final class Recorder {
        var destroyed = 0
    }

    struct Token: ~Copyable {
        let recorder: Recorder
        init(_ recorder: Recorder) { self.recorder = recorder }
        deinit { recorder.destroyed += 1 }
    }

    @Test
    func `a ~Copyable payload is held and torn down exactly once`() {
        let recorder = Recorder()
        do {

            var box = Ownership.Box<Token>(unchecked: Token(recorder), strategy: Keep<Token>.self)
            let unique = box.isUnique
            #expect(unique)
            #expect(recorder.destroyed == 0)
        }
        #expect(recorder.destroyed == 1)
    }

    @Test
    func `a ~Copyable payload survives a consuming move into the cell`() {
        let recorder = Recorder()
        let token = Token(recorder)
        do {
            let box = Ownership.Box<Token>(unchecked: token, strategy: Keep<Token>.self)
            _ = box
            #expect(recorder.destroyed == 0)
        }
        #expect(recorder.destroyed == 1)
    }

    struct Numbered: ~Copyable {
        var number: Int
        let recorder: Recorder
        deinit { recorder.destroyed += 1 }

        enum Strategy: Ownership.Clone {
            static func drain(_ value: inout Numbered) {}
            static func clone(_ value: borrowing Numbered) -> Numbered {
                Numbered(number: value.number, recorder: value.recorder)
            }
        }
    }

    @Test
    func `copy-on-write of a ~Copyable payload clones it and destroys each payload once`() {
        let recorder = Recorder()
        do {
            let a = Ownership.Box<Numbered>(Numbered(number: 1, recorder: recorder), strategy: Numbered.Strategy.self)
            var b = a
            b.value.number = 2
            #expect(a.value.number == 1)
            #expect(b.value.number == 2)
            #expect(recorder.destroyed == 0)
        }
        #expect(recorder.destroyed == 2)
    }

    @Test
    func `copying the cell shares the ~Copyable payload by reference, torn down once`() {
        let recorder = Recorder()
        do {
            var a = Ownership.Box<Token>(unchecked: Token(recorder), strategy: Keep<Token>.self)
            let identityA = a.identity
            let b = a
            let sharedA = a.isUnique
            #expect(!sharedA)
            #expect(b.identity == identityA)
            #expect(recorder.destroyed == 0)
        }
        #expect(recorder.destroyed == 1)
    }
}

extension `Ownership.Box Tests` {
    @Suite
    struct `Sendable box copies detach before concurrent mutation` {
        @Test(.hang)
        func `sendable copies detach before concurrent mutation`() async {
            let original = Ownership.Box<[Int]>([0])
            let results = await withTaskGroup(of: [Int].self) { group in
                for value in 1...32 {
                    group.addTask {
                        var local = original
                        local.value.append(value)
                        return local.value
                    }
                }
                var values: [[Int]] = []
                for await value in group { values.append(value) }
                return values
            }
            #expect(original.value == [0])
            #expect(results.count == 32)
            #expect(Set(results) == Set((1...32).map { [0, $0] }))
        }
    }
}

private enum Keep<Value: ~Copyable> {}

extension Keep: Ownership.Drain where Value: ~Copyable {
    static func drain(_ value: inout Value) {}
}

private final class Cell {
    var n: Int
    init(_ n: Int) { self.n = n }

    enum Strategy: Ownership.Clone {
        static func drain(_ value: inout Cell) {}
        static func clone(_ value: borrowing Cell) -> Cell { Cell(value.n) }
    }
}

private struct Recorded {
    var number: Int
    let drains: Drains

    enum Strategy: Ownership.Clone {
        static func drain(_ value: inout Recorded) {
            let number = value.number
            value.drains.values.withLock { $0.append(number) }
        }

        static func clone(_ value: borrowing Recorded) -> Recorded { copy value }
    }
}

private final class Drains: Sendable {
    // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
    let values = Mutex<[Int]>([])
}

extension `Ownership.Box Tests` {
    @Suite
    struct `Box copies share storage until one is mutated, and each storage is drained once` {
        @Test
        func `unshare() is true exactly when it copies shared storage`() {
            var a = Ownership.Box<Int>(1)
            let uniqueCopied = a.unshare()
            #expect(!uniqueCopied)
            let identity = a.identity
            var b = a
            let sharedCopied = b.unshare()
            #expect(sharedCopied)
            #expect(b.identity != identity)
            #expect(a.identity == identity)
            let bCopiedAgain = b.unshare()
            let aCopiedAgain = a.unshare()
            #expect(!bCopiedAgain)
            #expect(!aCopiedAgain)
        }

        @Test(.hang)
        func `mutating a shared box without a clone traps`() async {
            await #expect(processExitsWith: .failure) {
                var a = Ownership.Box<Int>(unchecked: 1, strategy: Keep<Int>.self)
                let b = a
                a.value = 2
                #expect(b.value == 1)
            }
        }

        @Test
        func `drain runs once per storage, on its value, when the last copy is dropped`() {
            let drains = Drains()
            do {
                let a = Ownership.Box<Recorded>(Recorded(number: 1, drains: drains), strategy: Recorded.Strategy.self)
                var b = a
                var c = a
                b.value.number = 2
                c.value.number = 3
                #expect(drains.values.withLock { $0 }.isEmpty)
                #expect(a.value.number == 1)
            }
            #expect(drains.values.withLock { $0 }.sorted() == [1, 2, 3])
        }
    }
}

extension `Ownership.Box Tests`.`Ownership boxes preserve value semantics through shared storage`.`Ownership box construction mutation and cloning preserve stored values` {
    @Test
    func `boxes of equal values are equal and hash alike, shared storage or not`() {
        let first = Ownership.Box(7)
        let second = Ownership.Box(7)
        #expect(first.identity != second.identity)
        #expect(first == second)
        #expect(first != Ownership.Box(8))
        #expect(Set([first, second, Ownership.Box(8)]).count == 2)
    }

    @Test
    func `equality follows the value and not the identity of the storage`() {
        let box = Ownership.Box(Double.nan)
        let copy = box
        #expect(box.identity == copy.identity)
        #expect(box != copy)
    }
}

private struct Column<Element: ~Copyable>: ~Copyable {
    var count: Int
}

private enum Columns<Element: ~Copyable> {}

extension Columns: Ownership.Drain where Element: ~Copyable {
    typealias Value = Column<Element>

    static func drain(_ value: inout Column<Element>) {}
}

extension Columns: Ownership.Clone {
    static func clone(_ value: borrowing Column<Element>) -> Column<Element> {
        Column(count: value.count)
    }
}

private func box<Element: ~Copyable>(of _: Element.Type) -> Ownership.Box<Column<Element>> {
    Ownership.Box(unchecked: Column(count: 1), strategy: Columns<Element>.self)
}

extension Column: Copyable where Element: Copyable {}

extension `Ownership.Box Tests`.`Ownership boxes preserve value semantics through shared storage`.`Mutating shared ownership boxes separates their values and storage identities` {
    @Test
    func `a box made where the element may be noncopyable clones a copyable one`() {
        let original = box(of: Int.self)
        var copy = original
        copy.unshare()
        unsafe copy.unguarded.count = 2
        let kept = unsafe original.unguarded.count
        let written = unsafe copy.unguarded.count
        #expect(kept == 1)
        #expect(written == 2)
    }
}
