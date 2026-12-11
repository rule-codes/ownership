extension Ownership.Erased {

    @safe
    @frozen public struct Token: Sendable {
        internal let _latch: Ownership.Latch<Ownership.Erased.Payload>

        internal init(_ latch: Ownership.Latch<Ownership.Erased.Payload>) {
            self._latch = latch
        }
    }
}

extension Ownership.Erased.Token {

    @unsafe
    // swift-linter:disable:next unsafe pointer in public signature
    // REASON: the pointer is the point of this declaration: it borrows or erases memory that the caller owns.
    public func store(_ raw: sending UnsafeMutableRawPointer) {
        unsafe _latch.store(Ownership.Erased.Payload(raw))
    }
}
