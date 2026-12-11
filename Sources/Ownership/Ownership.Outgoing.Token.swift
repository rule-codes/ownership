extension Ownership.Outgoing where V: ~Copyable {

    @frozen public struct Token: Sendable {
        internal let _latch: Ownership.Latch<V>

        internal init(_ latch: Ownership.Latch<V>) {
            self._latch = latch
        }
    }
}

extension Ownership.Outgoing.Token where V: ~Copyable {

    public func take() -> sending V {
        guard let value = _latch.take() else {
            preconditionFailure(
                "Ownership.Outgoing.Token.take(): called twice or on a latch that was never filled"
            )
        }
        return value
    }
}
