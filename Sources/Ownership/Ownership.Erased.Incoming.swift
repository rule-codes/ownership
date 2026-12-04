extension Ownership.Erased {

    /// A receiver that waits for one erased payload, stored through a `Token`.
    @safe
    public struct Incoming: ~Copyable, Sendable {
        internal let _latch: Ownership.Latch<Payload>

        public init() {
            _latch = Ownership.Latch()
        }
    }
}

extension Ownership.Erased.Incoming {

    public var token: Ownership.Erased.Token {
        Ownership.Erased.Token(_latch)
    }

    @unsafe
    public consuming func consume<T>(_ type: T.Type) -> T? {
        guard let payload = _latch.take() else { return nil }
        return unsafe payload.consume(type)
    }
}
