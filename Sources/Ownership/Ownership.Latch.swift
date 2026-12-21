public import Synchronization

extension Ownership {

    @safe
    // SAFETY: the atomic state owns the storage: a store publishes with release ordering and a take acquires, so exactly one thread reads or writes the value at a time.
    // swift-linter:disable:next unconditional unchecked sendable
    // REASON: a value enters only as `sending` and leaves only as `sending` through the atomic hand-off, so it is never shared between threads and need not be Sendable.
    public final class Latch<Value: ~Copyable>: @unchecked Sendable {

        @usableFromInline
        let _state: Atomic<Int>

        // SAFETY: the atomic state orders every access: one store writes it before a release, and one take that acquires moves it out, so the value moves between threads alone.
        @usableFromInline
        nonisolated(unsafe) var _storage: Value?

        public init(_ value: consuming sending Value) {
            _state = Atomic(State.initializing)
            unsafe _storage = .some(value)
            _state.store(State.full, ordering: .releasing)
        }

        public init() {
            _state = Atomic(State.empty)
            unsafe _storage = nil
        }
    }
}

extension Ownership.Latch where Value: ~Copyable {

    @usableFromInline
    typealias State = __OwnershipLatchState
}

extension Ownership.Latch where Value: ~Copyable {

    public func store(_ value: consuming sending Value) {

        let (reserved, original) = _state.compareExchange(
            expected: State.empty,
            desired: State.initializing,
            ordering: .acquiringAndReleasing
        )
        if !reserved {
            if original == State.full || original == State.initializing {
                preconditionFailure("Ownership.Latch: store() called when value already present")
            } else {
                preconditionFailure("Ownership.Latch: store() called after take()")
            }
        }

        unsafe _storage = .some(value)

        _state.store(State.full, ordering: .releasing)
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

        guard let value = unsafe _storage.take() else {
            preconditionFailure(
                "Ownership.Latch: state-CAS succeeded but _storage was nil — protocol violation"
            )
        }
        return value
    }
}

extension Ownership.Latch where Value: ~Copyable {

    public var hasValue: Bool {
        _state.load(ordering: .acquiring) == State.full
    }
}
