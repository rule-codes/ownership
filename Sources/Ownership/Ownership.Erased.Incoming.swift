extension Ownership.Erased {

    @safe
    @frozen public struct Incoming: ~Copyable, Sendable {
        @usableFromInline internal let _latch: Ownership.Latch<Payload>

        @inlinable public init() {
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
