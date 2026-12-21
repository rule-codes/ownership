extension Ownership.Box where Value: ~Copyable {

    /// The one heap object of a box: its strategy in the header and its value inline in the tail.
    @safe
    @usableFromInline
    internal final class Storage: ManagedBuffer<Strategy, Value> {

        /// Makes the storage of `value` in one allocation.
        @usableFromInline
        internal static func make(
            _ value: consuming Value,
            drain: @escaping @Sendable (inout Value) -> Void,
            clone: (@Sendable (borrowing Value) -> Value)? = nil
        ) -> Storage {
            let buffer = Storage.create(minimumCapacity: 1) { _ in Strategy(drain: drain, clone: clone) }
            let storage = unsafe unsafeDowncast(buffer, to: Storage.self)
            unsafe storage._payload.initialize(to: value)
            return storage
        }

        /// The address of the value, stable while the storage lives.
        @usableFromInline
        internal var _payload: UnsafeMutablePointer<Value> {
            unsafe withUnsafeMutablePointerToElements { unsafe $0 }
        }

        @usableFromInline
        internal var value: Value {
            unsafeAddress { unsafe UnsafePointer(_payload) }
            unsafeMutableAddress { unsafe _payload }
        }

        @usableFromInline
        internal var _drain: @Sendable (inout Value) -> Void { header.drain }

        @usableFromInline
        internal var _clone: (@Sendable (borrowing Value) -> Value)? { header.clone }

        deinit {
            _drain(&value)
            unsafe _payload.deinitialize(count: 1)
            _fixLifetime(self)
        }
    }
}
