extension Ownership.Box where Value: ~Copyable {

    @safe
    @usableFromInline
    internal class Storage: ManagedBuffer<Void, Value> {

        @usableFromInline
        internal func _drain() {}

        @usableFromInline
        internal func _sibling(_ value: consuming Value) -> Storage {
            preconditionFailure("every storage is a Draining or a Cloning")
        }

        @usableFromInline
        internal func _separated() -> Storage {
            preconditionFailure("Ownership.Box backing is shared but carries no clone strategy")
        }

        deinit {
            _drain()
            unsafe _payload.deinitialize(count: 1)
            _fixLifetime(self)
        }
    }
}

extension Ownership.Box.Storage where Value: ~Copyable {

    @inlinable
    internal static func adopt(
        _ buffer: ManagedBuffer<Void, Value>,
        _ value: consuming Value
    ) -> Ownership.Box<Value>.Storage {
        let storage = unsafe unsafeDowncast(buffer, to: Ownership.Box<Value>.Storage.self)
        unsafe storage._payload.initialize(to: value)
        return storage
    }

    @inlinable
    internal final var _payload: UnsafeMutablePointer<Value> {
        unsafe withUnsafeMutablePointerToElements { unsafe $0 }
    }

    @inlinable
    internal final var value: Value {
        unsafeAddress { unsafe UnsafePointer(_payload) }
        unsafeMutableAddress { unsafe _payload }
    }
}
