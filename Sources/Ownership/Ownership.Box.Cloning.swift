extension Ownership.Box where Value: ~Copyable {

    @usableFromInline
    internal final class Cloning<Strategy: Ownership.Clone>: Draining<Strategy>
    where Strategy.Value == Value, Strategy.Value: ~Copyable {

        @usableFromInline
        internal static func makeCloning(_ value: consuming Value) -> Storage {
            adopt(Cloning.create(minimumCapacity: 1) { _ in () }, value)
        }

        @usableFromInline
        override internal func _sibling(_ value: consuming Value) -> Storage {
            Self.makeCloning(value)
        }

        @usableFromInline
        override internal func _separated() -> Storage {
            Self.makeCloning(Strategy.clone(value))
        }
    }
}
