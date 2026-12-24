extension Ownership.Box where Value: ~Copyable {

    @safe
    @usableFromInline
    internal final class Storage: ManagedBuffer<Strategy, Value> {

        deinit {
            _drain(&value)
            unsafe _payload.deinitialize(count: 1)
            _fixLifetime(self)
        }
    }
}

extension Ownership.Box.Storage where Value: ~Copyable {

    @inlinable
    internal static func make(
        _ value: consuming Value,
        drain: @escaping @Sendable (inout Value) -> Void,
        clone: (@Sendable (borrowing Value) -> Value)? = nil
    ) -> Ownership.Box<Value>.Storage {
        let buffer = Self.create(minimumCapacity: 1) { _ in
            Ownership.Box<Value>.Strategy(drain: drain, clone: clone)
        }
        let storage = unsafe unsafeDowncast(buffer, to: Ownership.Box<Value>.Storage.self)
        unsafe storage._payload.initialize(to: value)
        return storage
    }

    @inlinable
    internal var _payload: UnsafeMutablePointer<Value> {
        unsafe withUnsafeMutablePointerToElements { unsafe $0 }
    }

    @inlinable
    internal var value: Value {
        unsafeAddress { unsafe UnsafePointer(_payload) }
        unsafeMutableAddress { unsafe _payload }
    }

    @inlinable
    internal var _drain: @Sendable (inout Value) -> Void { header.drain }

    @inlinable
    internal var _clone: (@Sendable (borrowing Value) -> Value)? { header.clone }
}
