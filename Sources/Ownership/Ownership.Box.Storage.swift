extension Ownership.Box where Value: ~Copyable {

    @safe
    @usableFromInline
    internal final class Storage: ManagedBuffer<Witness, Value> {

        @inlinable
        deinit {
            unsafe header.run(_payload, nil)
            _fixLifetime(self)
        }
    }
}

extension Ownership.Box.Storage where Value: ~Copyable {

    @inlinable
    internal static func uninitialized(_ witness: Ownership.Box<Value>.Witness) -> Ownership.Box<Value>.Storage {
        let buffer = Ownership.Box<Value>.Storage.create(minimumCapacity: 1) { _ in witness }
        return unsafe unsafeDowncast(buffer, to: Ownership.Box<Value>.Storage.self)
    }

    @inlinable
    internal static func make(
        _ value: consuming Value,
        _ witness: Ownership.Box<Value>.Witness
    ) -> Ownership.Box<Value>.Storage {
        let storage = uninitialized(witness)
        unsafe storage._payload.initialize(to: value)
        return storage
    }

    @inlinable
    internal final func _sibling(_ value: consuming Value) -> Ownership.Box<Value>.Storage {
        Self.make(value, header)
    }

    @inlinable
    internal final func _separated() -> Ownership.Box<Value>.Storage {
        let storage = Self.uninitialized(header)
        unsafe header.run(_payload, storage._payload)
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
