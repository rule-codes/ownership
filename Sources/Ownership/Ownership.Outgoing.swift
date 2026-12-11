extension Ownership {

    @frozen public struct Outgoing<V: ~Copyable>: ~Copyable {
        internal let _latch: Ownership.Latch<V>

        public init(_ value: consuming sending V) {
            _latch = Ownership.Latch(value)
        }
    }
}

extension Ownership.Outgoing where V: ~Copyable {

    public consuming func token() -> Token {
        Token(_latch)
    }
}
