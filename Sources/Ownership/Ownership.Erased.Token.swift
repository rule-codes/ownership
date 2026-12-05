extension Ownership.Erased {

    /// The `Sendable` side of an `Incoming`: stores one erased payload into it.
    @safe
    public struct Token: Sendable {
        internal let _latch: Ownership.Latch<Ownership.Erased.Payload>

        internal init(_ latch: Ownership.Latch<Ownership.Erased.Payload>) {
            self._latch = latch
        }
    }
}

extension Ownership.Erased.Token {

    @unsafe
    public func store(_ raw: sending UnsafeMutableRawPointer) {
        unsafe _latch.store(Ownership.Erased.Payload(raw))
    }
}
