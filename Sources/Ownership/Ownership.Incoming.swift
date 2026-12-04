extension Ownership {

    /// A receiver that waits for one value, stored through a `Sendable` token.
    public struct Incoming<V: ~Copyable>: ~Copyable {
        internal let _latch: Ownership.Latch<V>

        public init() {
            _latch = Ownership.Latch()
        }
    }
}

extension Ownership.Incoming: Sendable where V: AnyObject {}

extension Ownership.Incoming where V: ~Copyable {

    public var token: Token {
        Token(_latch)
    }

    public consuming func consume() -> sending V? {
        _latch.take()
    }
}
