extension Ownership.Mutable where Value: ~Copyable {

    // swift-linter:disable:next unchecked sendable without reason
    // REASON: this wrapper exists to send a Mutable across an isolation boundary on the caller's word that one thread at a time touches it; the reference itself is immutable.
    @frozen public struct Unchecked: @unchecked Sendable {

        public let mutable: Ownership.Mutable<Value>

        @inlinable
        public init(_ value: consuming Value) {
            self.mutable = Ownership.Mutable(value)
        }
    }
}
