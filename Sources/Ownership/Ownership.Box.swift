extension Ownership {

    @frozen
    public struct Box<Value: ~Copyable> {

        @usableFromInline
        internal var storage: Storage

        @inlinable
        public init(
            _ value: consuming Value,
            drain: @escaping @Sendable (inout Value) -> Void,
            clone: (@Sendable (borrowing Value) -> Value)? = nil
        ) {
            self.storage = Storage.make(value, drain: drain, clone: clone)
        }

        @inlinable
        internal init(storage: consuming Storage) {
            self.storage = storage
        }
    }
}

extension Ownership.Box where Value: Copyable {

    @inlinable
    public init(_ value: consuming Value) {
        self.init(value, drain: { _ in }, clone: { $0 })
    }
}

extension Ownership.Box where Value: ~Copyable {

    @inlinable
    public var isUnique: Bool {
        mutating get { isKnownUniquelyReferenced(&storage) }
    }

    @inlinable
    @discardableResult
    public mutating func unshare() -> Bool {
        guard !isKnownUniquelyReferenced(&storage) else { return false }
        _separate()
        return true
    }

    @inlinable
    @inline(never)
    internal mutating func _separate() {
        guard let clone = storage._clone else {

            preconditionFailure("Ownership.Box backing is shared but carries no clone strategy")
        }
        storage = Storage.make(clone(storage.value), drain: storage._drain, clone: storage._clone)
    }
}

extension Ownership.Box where Value: ~Copyable {

    @inlinable
    public var value: Value {
        _read { yield storage.value }
        _modify {
            unshare()
            yield &storage.value
        }
    }

    @unsafe
    @inlinable
    public var unguarded: Value {
        unsafeAddress { unsafe UnsafePointer(storage._payload) }
        unsafeMutableAddress { unsafe storage._payload }
    }

    @inlinable
    public var identity: ObjectIdentifier {
        ObjectIdentifier(storage)
    }
}

extension Ownership.Box where Value: Copyable {

    @inlinable
    public borrowing func clone() -> Ownership.Box<Value> {
        Ownership.Box(storage: Storage.make(storage.value, drain: storage._drain, clone: storage._clone))
    }
}

// SAFETY: Box is copy-on-write: every write goes through `unshare()` first, so a storage that two threads share is only read, and the value it holds is Sendable.
extension Ownership.Box: @unchecked Swift::Sendable where Value: Swift::Sendable & ~Copyable {}

extension Ownership.Box: Swift::Equatable where Value: Swift::Equatable {

    @inlinable
    public static func == (lhs: Self, rhs: Self) -> Swift::Bool {
        lhs.value == rhs.value
    }
}

extension Ownership.Box: Swift::Hashable where Value: Swift::Hashable {

    @inlinable
    public func hash(into hasher: inout Swift::Hasher) {
        hasher.combine(value)
    }
}
