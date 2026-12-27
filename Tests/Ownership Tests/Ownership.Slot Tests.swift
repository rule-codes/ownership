import Ownership
import Synchronization
import Testing

enum `Ownership.Slot Tests` {}

extension `Ownership.Slot Tests` {
    @Suite
    struct `Ownership slots preserve reusable storage and value transfer` {
    }
}

extension `Ownership.Slot Tests`.`Ownership slots preserve reusable storage and value transfer` {
    @Suite struct `Slot construction storage and consumption preserve occupancy` {}

    @Suite struct `Occupied slots reject replacement while consumed slots remain reusable` {}

    @Suite struct `Slots preserve struct class and noncopyable payloads through repeated cycles` {}

    @Suite struct `Concurrent slot producers and consumers transfer every value once` {}
}

extension `Ownership.Slot Tests`.`Ownership slots preserve reusable storage and value transfer`.`Slot construction storage and consumption preserve occupancy` {
    @Test
    func `init() creates an empty slot`() {
        let slot = Ownership.Slot<Int>()
        #expect(slot.isEmpty)
        #expect(!slot.isFull)
    }

    @Test
    func `init(_:) creates a full slot`() {
        let slot = Ownership.Slot<Int>(42)
        #expect(slot.isFull)
        #expect(!slot.isEmpty)
    }

    @Test
    func `store(_:) on empty slot returns nil`() {
        let slot = Ownership.Slot<Int>()
        #expect(slot.store(42) == nil)
        #expect(slot.isFull)
    }

    @Test
    func `take() on full slot returns the stored value`() {
        let slot = Ownership.Slot<Int>(17)
        let taken = slot.take()
        #expect(taken == 17)
        #expect(slot.isEmpty)
    }

    @Test
    func `take() on empty slot returns nil`() {
        let slot = Ownership.Slot<Int>()
        #expect(slot.take() == nil)
    }
}

extension `Ownership.Slot Tests`.`Ownership slots preserve reusable storage and value transfer`.`Occupied slots reject replacement while consumed slots remain reusable` {
    @Test
    func `store(_:) on full slot bounces the value back`() {
        let slot = Ownership.Slot<Int>(1)
        if let returned = slot.store(2) {
            #expect(returned == 2)

            #expect(slot.take() == 1)
        } else {
            Issue.record("Expected bounce-back on a full slot")
        }
    }

    @Test
    func `the unchecked store and take round-trip a value`() {
        let slot = Ownership.Slot<Int>()
        slot.store(__unchecked: 99)
        #expect(slot.isFull)
        let taken = slot.take(__unchecked: ())
        #expect(taken == 99)
        #expect(slot.isEmpty)
    }

    @Test
    func `store then take cycle leaves slot reusable`() {
        let slot = Ownership.Slot<Int>()
        for value in [1, 2, 3, 4] {
            #expect(slot.store(value) == nil)
            #expect(slot.take() == value)
        }
    }
}

extension `Ownership.Slot Tests`.`Ownership slots preserve reusable storage and value transfer`.`Slots preserve struct class and noncopyable payloads through repeated cycles` {
    @Test
    func `An ownership slot transfers the stored struct value`() {
        struct Pair: Equatable {
            var a: Int
            var b: Int
        }
        let slot = Ownership.Slot<Pair>()
        slot.store(__unchecked: Pair(a: 1, b: 2))
        #expect(slot.take() == Pair(a: 1, b: 2))
    }

    @Test
    func `An ownership slot transfers the stored class payload`() {

        final class Box {
            let id: Int
            init(_ id: Int) { self.id = id }
        }
        let slot = Ownership.Slot<Box>()
        slot.store(__unchecked: Box(7))
        let taken = slot.take()
        #expect(taken?.id == 7)
    }

    @Test
    func `slot is reusable across many store/take cycles`() {
        let slot = Ownership.Slot<Int>()
        var total = 0
        for i in (1...100) {
            slot.store(__unchecked: i)
            total += slot.take(__unchecked: ())
        }
        #expect(total == 100 * 101 / 2)
    }

    @Test
    func `isEmpty / isFull work with ~Copyable Value`() {
        struct Handle: ~Copyable { let fd: Int32 }
        let slot = Ownership.Slot<Handle>()
        let empty = slot.isEmpty
        let full = slot.isFull
        #expect(empty)
        #expect(!full)
        slot.store(__unchecked: Handle(fd: 11))
        let emptyAfterStore = slot.isEmpty
        let fullAfterStore = slot.isFull
        #expect(!emptyAfterStore)
        #expect(fullAfterStore)
        _ = slot.take()
    }
}

extension `Ownership.Slot Tests`.`Ownership slots preserve reusable storage and value transfer`.`Concurrent slot producers and consumers transfer every value once` {
    @Test(.timeLimit(.minutes(1)))
    func `concurrent single-producer single-consumer store take never loses or duplicates a value`()
        async
    {
        let slot = Ownership.Slot<Int>()
        let iterations = 200_000

        let consumed = await withTaskGroup(of: [Int].self) { group in
            group.addTask {
                var next = 1
                var produced = 0
                while produced < iterations {
                    if slot.store(next) == nil {
                        next += 1
                        produced += 1
                    }
                }
                return []
            }
            group.addTask {
                var taken: [Int] = []
                taken.reserveCapacity(iterations)
                while taken.count < iterations {
                    if let value = slot.take() {
                        taken.append(value)
                    }
                }
                return taken
            }
            var result: [Int] = []
            for await partial in group where !partial.isEmpty {
                result = partial
            }
            return result
        }

        #expect(consumed.count == iterations)
        #expect(consumed == Array(1...iterations))
    }
}

private final class SlotDestructions: Sendable {
    let count = Atomic<Int>(0)
}

extension `Ownership.Slot Tests` {
    @Suite
    struct `Unchecked slot access traps where checked access hands back` {
        @Test(.timeLimit(.minutes(1)))
        func `the unchecked store into a full slot traps`() async {
            await #expect(processExitsWith: .failure) {
                let slot = Ownership.Slot(1)
                slot.store(__unchecked: 2)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `the unchecked take of an empty slot traps`() async {
            await #expect(processExitsWith: .failure) {
                let slot = Ownership.Slot<Int>()
                _ = slot.take(__unchecked: ())
            }
        }

        @Test
        func `dropping a full slot destroys its value`() {
            let destructions = SlotDestructions()
            struct Payload: ~Copyable {
                let destructions: SlotDestructions
                deinit { destructions.count.add(1, ordering: .sequentiallyConsistent) }
            }
            do {
                let slot = Ownership.Slot(Payload(destructions: destructions))
                #expect(slot.isFull)
                #expect(destructions.count.load(ordering: .sequentiallyConsistent) == 0)
            }
            #expect(destructions.count.load(ordering: .sequentiallyConsistent) == 1)
        }
    }
}
