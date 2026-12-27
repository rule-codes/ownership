extension Ownership.Outgoing where V: ~Copyable {

    @frozen public struct Token {
        internal let _latch: Ownership.Latch<V>

        internal init(_ latch: Ownership.Latch<V>) {
            self._latch = latch
        }
    }
}

extension Ownership.Outgoing.Token where V: ~Copyable {

    public func take() -> sending V? {
        _latch.take()
    }
}
