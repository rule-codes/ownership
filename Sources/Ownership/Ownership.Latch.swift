public import Synchronization

extension Ownership {

    @safe
    // SAFETY: the atomic state owns the storage: a store publishes with release ordering and a take acquires, so exactly one thread reads or writes the value at a time.
    // swift-linter:disable:next unconditional unchecked sendable
    // REASON: a value enters only as `sending` and leaves only as `sending` through the atomic hand-off, so it is never shared between threads and need not be Sendable.
    public final class Latch<Value: ~Copyable>: @unchecked Sendable {

        @usableFromInline
        let _state: Atomic<Int>

        @usableFromInline
        var _storage: Value?

        public init(_ value: consuming sending Value) {
            _state = Atomic(State.initializing)
            _storage = .some(value)
            _state.store(State.full, ordering: .releasing)
        }

        public init() {
            _state = Atomic(State.empty)
            _storage = nil
        }
    }
}

extension Ownership.Latch where Value: ~Copyable {

    @usableFromInline
    typealias State = __OwnershipLatchState
}

extension Ownership.Latch where Value: ~Copyable {

    public func store(_ value: consuming sending Value) -> sending Value? {

        let (reserved, _) = _state.compareExchange(
            expected: State.empty,
            desired: State.initializing,
            ordering: .acquiringAndReleasing
        )
        guard reserved else {
            return value
        }

        _storage = .some(value)

        _state.store(State.full, ordering: .releasing)
        return nil
    }
}

extension Ownership.Latch where Value: ~Copyable {

    public func take() -> sending Value? {

        let (exchanged, _) = _state.compareExchange(
            expected: State.full,
            desired: State.taken,
            ordering: .acquiringAndReleasing
        )
        guard exchanged else {
            return nil
        }

        return _storage.take()
    }
}

extension Ownership.Latch where Value: ~Copyable {

    public var hasValue: Bool {
        _state.load(ordering: .acquiring) == State.full
    }
}
