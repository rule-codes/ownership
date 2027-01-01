#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Ownership
    import Testing

    private let mostRunsOfOneCall = 22

    private final class Probe {}

    @inline(never) @_lifetime(borrow single)
    private func borrow(_ single: borrowing Single) -> Ownership.Borrow<Single> { Ownership.Borrow<Single>(borrowing: single) }

    private protocol Making {
        func drained()
        func cloned()
    }

    private enum Keep<Value>: Ownership.Clone {
        static func drain(_ value: inout Value) {}
        static func clone(_ value: borrowing Value) -> Value { copy value }
    }

    private enum Drop<Value>: Ownership.Drain {
        static func drain(_ value: inout Value) {}
    }

    private struct Maker<Value>: Making {
        let value: Value

        func drained() {
            Benchmark.consume(Ownership.Box(unchecked: value, strategy: Drop<Value>.self).identity)
        }

        func cloned() {
            Benchmark.consume(Ownership.Box(value, strategy: Keep<Value>.self).identity)
        }
    }

    private struct Single: ~Copyable {
        var number: Int
    }

    extension Allocations {

        @Test
        func `Each box holds its value in one heap storage`() {
            Self.record("Ownership.Box.init(_:)", expected: 1) {
                Benchmark.consume(Ownership.Box(1).value)
            }
            Self.record("Ownership.Box.init(unchecked:strategy:)", expected: 1) {
                Benchmark.consume(Ownership.Box(unchecked: 1, strategy: Drop<Int>.self).identity)
            }
            Self.record("Ownership.Box.init(_:strategy:)", expected: 1) {
                Benchmark.consume(Ownership.Box(1, strategy: Keep<Int>.self).identity)
            }
            let maker: any Making = Maker(value: 1)
            Self.record("Ownership.Box.init(unchecked:strategy:)", expected: 2) {
                maker.drained()
            }
            Self.record("Ownership.Box.init(_:strategy:)", expected: 2) {
                maker.cloned()
            }
            let box = Ownership.Box(1)
            Self.record("Ownership.Box.clone()", expected: 1) {
                Benchmark.consume(box.clone().value)
            }
            Self.record("Ownership.Box.unshare()", expected: 1) {
                var shared = box
                Benchmark.consume(shared.unshare())
                Benchmark.consume(shared.value)
            }
            Self.record("Ownership.Box.isUnique", expected: 0) {
                var copy = box
                Benchmark.consume(copy.isUnique)
            }
        }

        @Test
        func `A unique value lives in one heap cell`() {
            Self.record("Ownership.Unique.init(_:)", expected: 1) {
                Benchmark.consume(Ownership.Unique(1).value)
            }
            let unique = Ownership.Unique(1)
            Self.record("Ownership.Unique.clone()", expected: 1) {
                Benchmark.consume(unique.clone().value)
            }
            Self.record("Ownership.Unique.span", expected: 0) {
                Benchmark.consume(unique.span.count)
            }
            var mutable = Ownership.Unique(1)
            Self.record("Ownership.Unique.mutableSpan", expected: 0) {
                Benchmark.consume(mutable.mutableSpan.count)
            }
            let pool = (0..<mostRunsOfOneCall).map { _ in Ownership.Slot(Ownership.Unique(1)) }
            var next = 0
            Self.record("Ownership.Unique.consume()", expected: 0) {
                let taken = pool[next].take()!
                next += 1
                Benchmark.consume(taken.consume())
            }
            Self.record("Ownership.Unique.address", expected: 0) {
                Benchmark.consume(unsafe unique.address.pointee)
            }
            let leaked = (0..<mostRunsOfOneCall).map { _ in Ownership.Slot(Ownership.Unique(1)) }
            var index = 0
            Self.record("Ownership.Unique.leak()", expected: 0) {
                let address = unsafe leaked[index].take()!.leak()
                index += 1
                unsafe Benchmark.consume(address.pointee)
                unsafe address.deallocate()
            }
        }

        @Test
        func `An outgoing value moves through one latch`() {
            Self.record("Ownership.Outgoing.init(_:)", expected: 1) {
                let outgoing = Ownership.Outgoing(1)
                Benchmark.consume(outgoing.token().take())
            }
            let pool = (0..<mostRunsOfOneCall).map { _ in Ownership.Slot(Ownership.Outgoing(1)) }
            var next = 0
            Self.record("Ownership.Outgoing.token()", expected: 0) {
                let outgoing = pool[next].take()!
                next += 1
                Benchmark.consume(outgoing.token().take())
            }
            let tokens = (0..<mostRunsOfOneCall).map { _ in Ownership.Outgoing(1).token() }
            var taken = 0
            Self.record("Ownership.Outgoing.Token.take()", expected: 0) {
                Benchmark.consume(tokens[taken].take())
                taken += 1
            }
        }

        @Test
        func `An incoming value fills its latch once`() {
            let tokens = (0..<mostRunsOfOneCall).map { _ in Ownership.Incoming<Int>().token }
            var stored = 0
            Self.record("Ownership.Incoming.Token.store(_:)", expected: 1) {
                Benchmark.consume(tokens[stored].store(1))
                stored += 1
            }
            let pool = (0..<mostRunsOfOneCall).map { _ in
                let incoming = Ownership.Incoming<Int>()
                _ = incoming.token.store(1)
                return Ownership.Slot(incoming)
            }
            var next = 0
            Self.record("Ownership.Incoming.consume()", expected: 0) {
                let incoming = pool[next].take()!
                next += 1
                Benchmark.consume(incoming.consume())
            }
        }

        @Test
        func `A latch stores its value in one heap cell`() {
            let latches = (0..<mostRunsOfOneCall).map { _ in Ownership.Latch<Int>() }
            var next = 0
            Self.record("Ownership.Latch.store(_:)", expected: 1) {
                Benchmark.consume(latches[next].store(1))
                next += 1
            }
        }

        @Test
        func `A slot moves a value in and out without allocating`() {
            let slot = Ownership.Slot<Int>()
            Self.record("Ownership.Slot.store(__unchecked:)", expected: 0) {
                slot.store(__unchecked: 1)
                Benchmark.consume(slot.take())
            }
            Self.record("Ownership.Slot.take(__unchecked:)", expected: 0) {
                _ = slot.store(1)
                Benchmark.consume(slot.take(__unchecked: ()))
            }
        }

        @Test
        func `A borrow points at its value`() {
            let pointer = UnsafeMutablePointer<Int>.allocate(capacity: 1)
            unsafe pointer.initialize(to: 1)
            defer { unsafe pointer.deallocate() }
            let owner = 0
            Self.record("Ownership.Borrow.init(_:)", expected: 0) {
                let borrow = unsafe Ownership.Borrow(UnsafePointer(pointer))
                Benchmark.consume(borrow.value)
            }
            Self.record("Ownership.Borrow.init(unsafeAddress:borrowing:)", expected: 0) {
                let borrow = unsafe Ownership.Borrow(unsafeAddress: UnsafePointer(pointer), borrowing: owner)
                Benchmark.consume(borrow.value)
            }
            Self.record("Ownership.Borrow.init(unsafeRawAddress:borrowing:)", expected: 0) {
                let borrow = unsafe Ownership.Borrow<Int>(
                    unsafeRawAddress: UnsafeRawPointer(pointer),
                    borrowing: owner
                )
                Benchmark.consume(borrow.value)
            }
            let number = 1
            Self.record("Ownership.Borrow.init(borrowing: Value) where Value: Copyable", expected: 1) {
                let borrow = Ownership.Borrow(borrowing: number)
                Benchmark.consume(borrow.value)
            }
            let single = Single(number: 1)
            Self.record("Ownership.Borrow.init(borrowing: Value)", expected: 0) {
                let borrow = borrow(single)
                Benchmark.consume(borrow.value.number)
            }
        }

        @Test
        func `An inout points at its value`() {
            let pointer = UnsafeMutablePointer<Int>.allocate(capacity: 1)
            unsafe pointer.initialize(to: 1)
            defer { unsafe pointer.deallocate() }
            var owner = 0
            Self.record("Ownership.Inout.init(_:)", expected: 0) {
                let mutable = unsafe Ownership.Inout(pointer)
                Benchmark.consume(mutable.value)
            }
            Self.record("Ownership.Inout.init(unsafeAddress:mutating:)", expected: 0) {
                let mutable = unsafe Ownership.Inout(unsafeAddress: pointer, mutating: &owner)
                Benchmark.consume(mutable.value)
            }
            Self.record("Ownership.Inout.init(unsafeRawAddress:mutating:)", expected: 0) {
                let mutable = unsafe Ownership.Inout<Int>(
                    unsafeRawAddress: UnsafeMutableRawPointer(pointer),
                    mutating: &owner
                )
                Benchmark.consume(mutable.value)
            }
            var number = 1
            Self.record("Ownership.Inout.init(mutating:)", expected: 0) {
                let mutable = Ownership.Inout(mutating: &number)
                mutable.value += 1
                Benchmark.consume(mutable.value)
            }
            Self.record("Ownership.Inout.value where Value: Copyable", expected: 0) {
                let mutable = Ownership.Inout(mutating: &number)
                Benchmark.consume(mutable.value)
            }
            var single = Single(number: 1)
            Self.record("Ownership.Inout.value", expected: 0) {
                let mutable = Ownership.Inout<Single>(mutating: &single)
                mutable.value.number += 1
                Benchmark.consume(mutable.value.number)
            }
        }

        @Test
        func `A retained reference takes no allocation`() {
            let probe = Probe()
            Self.record("Ownership.Retained.init(_: T)", expected: 0) {
                let retained = unsafe Ownership.Retained(probe)
                Benchmark.consume(retained.consume() === probe)
            }
            Self.record("Ownership.Retained.init(_: UnsafeRawPointer)", expected: 0) {
                let raw = unsafe UnsafeRawPointer(Unmanaged.passRetained(probe).toOpaque())
                let retained = unsafe Ownership.Retained<Probe>(raw)
                Benchmark.consume(retained.consume() === probe)
            }
            Self.record("Ownership.Retained.consume()", expected: 0) {
                let retained = unsafe Ownership.Retained(probe)
                Benchmark.consume(retained.consume() === probe)
            }
        }

        @Test
        func `An erased value lives in one heap block`() {
            Self.record("Ownership.Erased.make(_:)", expected: 1) {
                let raw = unsafe Ownership.Erased.make(1)
                unsafe Ownership.Erased.destroy(raw)
            }
            let consumed = (0..<mostRunsOfOneCall).map { _ in unsafe Ownership.Erased.make(1) }
            var nextConsumed = 0
            Self.record("Ownership.Erased.consume(_:)", expected: 0) {
                let value: Int = unsafe Ownership.Erased.consume(consumed[nextConsumed])
                nextConsumed += 1
                Benchmark.consume(value)
            }
            let destroyed = (0..<mostRunsOfOneCall).map { _ in unsafe Ownership.Erased.make(1) }
            var nextDestroyed = 0
            Self.record("Ownership.Erased.destroy(_:)", expected: 0) {
                unsafe Ownership.Erased.destroy(destroyed[nextDestroyed])
                nextDestroyed += 1
            }
            let raw = unsafe Ownership.Erased.make(1)
            defer { unsafe Ownership.Erased.destroy(raw) }
            Self.record("Ownership.Erased.Pointer.init(_:)", expected: 0) {
                let pointer = unsafe Ownership.Erased.Pointer(raw)
                Benchmark.consume(unsafe pointer.raw == raw)
            }
            let tokens = (0..<mostRunsOfOneCall).map { _ in Ownership.Erased.Incoming().token }
            let payloads = (0..<mostRunsOfOneCall).map { _ in Int(bitPattern: unsafe Ownership.Erased.make(1)) }
            var stored = 0
            Self.record("Ownership.Erased.Token.store(_:)", expected: 1) {
                _ = unsafe tokens[stored].store(UnsafeMutableRawPointer(bitPattern: payloads[stored])!)
                stored += 1
            }
            let pool = (0..<mostRunsOfOneCall).map { _ in
                let incoming = Ownership.Erased.Incoming()
                _ = unsafe incoming.token.store(Ownership.Erased.make(1))
                return Ownership.Slot(incoming)
            }
            var next = 0
            Self.record("Ownership.Erased.Incoming.consume(_:)", expected: 0) {
                let incoming = pool[next].take()!
                next += 1
                Benchmark.consume(unsafe incoming.consume(Int.self))
            }
        }
    }
#endif
