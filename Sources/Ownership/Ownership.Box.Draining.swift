extension Ownership.Box where Value: ~Copyable {

    @usableFromInline
    internal class Draining<Strategy: Ownership.Drain>: Storage
    where Strategy.Value == Value, Strategy.Value: ~Copyable {

        @usableFromInline
        internal static func make(_ value: consuming Value) -> Storage {
            adopt(Draining.create(minimumCapacity: 1) { _ in () }, value)
        }

        @usableFromInline
        override internal func _drain() {
            Strategy.drain(&value)
        }

        @usableFromInline
        override internal func _sibling(_ value: consuming Value) -> Storage {
            Self.make(value)
        }
    }
}
