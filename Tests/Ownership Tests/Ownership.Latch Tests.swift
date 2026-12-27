import Ownership
import Synchronization
import Testing

enum `Ownership.Latch Tests` {}

extension `Ownership.Latch Tests` {
    @Suite
    struct `Latches publish and transfer one stored value` {
    }
}

extension `Ownership.Latch Tests`.`Latches publish and transfer one stored value` {
    @Suite struct `Latch construction publication and consumption preserve occupancy` {}

    @Suite struct `Latch state distinguishes empty stored and consumed values` {}

    @Suite struct `Latches transfer class and noncopyable payloads to a single consumer` {}
}

extension `Ownership.Latch Tests`.`Latches publish and transfer one stored value`.`Latch construction publication and consumption preserve occupancy` {
    @Test
    func `init() creates an empty latch`() {
        let latch = Ownership.Latch<Int>()
        #expect(!latch.hasValue)
    }

    @Test
    func `init(_:) creates a full latch`() {
        let latch = Ownership.Latch<Int>(42)
        #expect(latch.hasValue)
    }

    @Test
    func `store(_:) publishes the value`() {
        let latch = Ownership.Latch<Int>()
        #expect(latch.store(42) == nil)
        #expect(latch.hasValue)
    }

    @Test
    func `take() returns the stored value and empties the latch`() {
        let latch = Ownership.Latch<Int>(17)
        let taken = latch.take()
        #expect(taken == 17)
        #expect(!latch.hasValue)
    }

    @Test
    func `take() returns nil on an empty latch`() {
        let latch = Ownership.Latch<Int>()
        #expect(latch.take() == nil)
    }
}

extension `Ownership.Latch Tests`.`Latches publish and transfer one stored value`.`Latch state distinguishes empty stored and consumed values` {
    @Test
    func `take() after take() returns nil`() {
        let latch = Ownership.Latch<Int>(3)
        #expect(latch.take() == 3)
        #expect(latch.take() == nil)
    }

    @Test
    func `store then take round-trips a struct Value`() {
        struct Payload: Equatable {
            var a: Int
            var b: Int
        }
        let latch = Ownership.Latch<Payload>()
        #expect(latch.store(Payload(a: 1, b: 2)) == nil)
        #expect(latch.take() == Payload(a: 1, b: 2))
    }

    @Test
    func `hasValue is false for a fresh empty latch`() {
        let latch = Ownership.Latch<String>()
        #expect(!latch.hasValue)
    }

    @Test
    func `hasValue is true only until take() consumes the value`() {
        let latch = Ownership.Latch<String>("payload")
        #expect(latch.hasValue)
        _ = latch.take()
        #expect(!latch.hasValue)
    }
}

extension `Ownership.Latch Tests`.`Latches publish and transfer one stored value`.`Latches transfer class and noncopyable payloads to a single consumer` {
    @Test
    func `latch carries a class reference identity across take`() {
        final class Marker: Sendable {
            let tag: Int
            init(_ tag: Int) { self.tag = tag }
        }
        let original = Marker(7)
        let latch = Ownership.Latch<Marker>(original)
        let received = latch.take()
        #expect(received === original)
    }

    @Test
    func `latch works with ~Copyable Value`() {
        struct Handle: ~Copyable { let fd: Int32 }
        let latch = Ownership.Latch<Handle>()
        #expect(!latch.hasValue)
        let refused = latch.store(Handle(fd: 11)) != nil
        #expect(!refused)
        #expect(latch.hasValue)
        guard let handle = latch.take() else {
            Issue.record("expected take() to return .some after store()")
            return
        }
        #expect(handle.fd == 11)
        #expect(!latch.hasValue)
    }

    @Test
    func `shared latch delivers to a single consumer across captures`() {
        let latch = Ownership.Latch<Int>()

        let alias = latch
        #expect(latch.store(123) == nil)
        #expect(alias.hasValue)
        #expect(alias.take() == 123)
        #expect(!latch.hasValue)
    }
}

private final class LatchDestructions: Sendable {
    let count = Atomic<Int>(0)
}

extension `Ownership.Latch Tests` {
    @Suite
    struct `Latch transfers preserve single delivery and payload destruction` {
        @Test(.timeLimit(.minutes(1)))
        func `initialization transfers a disconnected mutable object to another task`() async {
            final class Payload {
                var value: Int
                init(_ value: Int) { self.value = value }
            }
            let payload = Payload(41)
            let identity = ObjectIdentifier(payload)
            let latch = Ownership.Latch(payload)
            let result = await Task.detached {
                guard let received = latch.take() else { return false }
                received.value += 1
                return ObjectIdentifier(received) == identity && received.value == 42
            }.value
            #expect(result)
            #expect(!latch.hasValue)
        }

        @Test(.timeLimit(.minutes(1)))
        func `concurrent takers receive a noncopyable payload exactly once`() async {
            struct Payload: ~Copyable { let value: Int }
            let latch = Ownership.Latch(Payload(value: 42))
            let values = await withTaskGroup(of: Int?.self) { group in
                for _ in 0..<64 {
                    group.addTask {
                        guard let received = latch.take() else { return nil }
                        return received.value
                    }
                }
                var result: [Int] = []
                for await value in group {
                    if let value { result.append(value) }
                }
                return result
            }
            #expect(values == [42])
            #expect(!latch.hasValue)
        }

        @Test
        func `dropping a full latch destroys its noncopyable payload exactly once`() {
            let destructions = LatchDestructions()
            struct Payload: ~Copyable {
                let destructions: LatchDestructions
                deinit { destructions.count.add(1, ordering: .sequentiallyConsistent) }
            }
            do {
                let latch = Ownership.Latch(Payload(destructions: destructions))
                #expect(latch.hasValue)
                #expect(destructions.count.load(ordering: .sequentiallyConsistent) == 0)
            }
            #expect(destructions.count.load(ordering: .sequentiallyConsistent) == 1)
        }

        @Test
        func `taking a payload makes its recipient responsible for destruction`() {
            let destructions = LatchDestructions()
            struct Payload: ~Copyable {
                let destructions: LatchDestructions
                deinit { destructions.count.add(1, ordering: .sequentiallyConsistent) }
            }
            let latch = Ownership.Latch(Payload(destructions: destructions))
            do {
                guard let payload = latch.take() else {
                    Issue.record("Expected the initialized payload")
                    return
                }
                #expect(!latch.hasValue)
                #expect(destructions.count.load(ordering: .sequentiallyConsistent) == 0)
                _ = consume payload
            }
            #expect(destructions.count.load(ordering: .sequentiallyConsistent) == 1)
        }

        @Test
        func `storing into a full latch gives the value back and keeps the first`() {
            let latch = Ownership.Latch(1)
            #expect(latch.store(2) == 2)
            #expect(latch.take() == 1)
        }

        @Test
        func `storing after consumption gives the value back and leaves the latch empty`() {
            let latch = Ownership.Latch(1)
            #expect(latch.take() == 1)
            #expect(latch.store(2) == 2)
            #expect(!latch.hasValue)
            #expect(latch.take() == nil)
        }

        @Test(.timeLimit(.minutes(1)))
        func `of concurrent stores one is kept and every other value comes back`() async {
            let latch = Ownership.Latch<Int>()
            let refused = await withTaskGroup(of: Int?.self) { group in
                for value in 0..<64 {
                    group.addTask { latch.store(value) }
                }
                var result: Set<Int> = []
                for await value in group {
                    if let value { result.insert(value) }
                }
                return result
            }
            #expect(refused.count == 63)
            #expect(latch.take().map { refused.union([$0]) } == Set(0..<64))
        }
    }
}
