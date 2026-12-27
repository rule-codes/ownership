extension Ownership.Incoming where V: ~Copyable {

    @frozen public struct Token {
        internal let _latch: Ownership.Latch<V>

        internal init(_ latch: Ownership.Latch<V>) {
            self._latch = latch
        }
    }
}

extension Ownership.Incoming.Token where V: ~Copyable {

    public func store(_ value: consuming sending V) -> sending V? {
        _latch.store(value)
    }
}
