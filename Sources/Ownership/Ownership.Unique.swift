public import Standard_Library_Extensions_Span

extension Ownership {

    @safe
    @frozen
    public struct Unique<Value: ~Copyable>: ~Copyable {

        @usableFromInline
        internal let _storage: UnsafeMutablePointer<Value>

        @inlinable
        public init(_ initialValue: consuming Value) {
            let storage = UnsafeMutablePointer<Value>.allocate(capacity: 1)
            unsafe storage.initialize(to: initialValue)
            unsafe self._storage = storage
        }

        deinit {
            unsafe _storage.deinitialize(count: 1)
            unsafe _storage.deallocate()
        }
    }
}

extension Ownership.Unique where Value: ~Copyable {

    @inlinable
    public var value: Value {
        _read { yield unsafe _storage.pointee }
        _modify { yield unsafe &_storage.pointee }
    }
}

extension Ownership.Unique where Value: ~Copyable {

    public consuming func consume() -> Value {
        let value = unsafe _storage.move()
        unsafe _storage.deallocate()
        discard self
        return value
    }
}

extension Ownership.Unique where Value: ~Copyable {

    @inlinable
    public var span: Swift::Span<Value> {
        @_lifetime(borrow self)
        borrowing get {
            unsafe Span(_unsafeStart: _storage, count: 1)
        }
    }

    @inlinable
    public var mutableSpan: Span<Value>.Mutable {
        @_lifetime(&self)
        mutating get {
            unsafe Span<Value>.Mutable(_unsafeStart: _storage, count: 1)
        }
    }
}

// SAFETY: Unique is noncopyable and owns its pointer alone, so the pointer moves with its single owner and the value it holds is Sendable.
extension Ownership.Unique: @unchecked Swift::Sendable where Value: ~Copyable & Swift::Sendable {}

extension Ownership.Unique where Value: ~Copyable {
    @unsafe
    @inlinable
    public var address: UnsafeMutablePointer<Value> {
        unsafe _storage
    }

    @unsafe
    @inlinable
    public consuming func leak() -> UnsafeMutablePointer<Value> {
        let address = unsafe _storage
        discard self
        return unsafe address
    }
}
