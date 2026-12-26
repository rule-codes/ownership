extension Ownership {

    @frozen
    public struct Box<Value: ~Copyable> {

        @usableFromInline
        internal var storage: Storage

        @inlinable
        public init<Strategy: Ownership.Drain>(_ value: consuming Value, strategy: Strategy.Type)
        where Strategy.Value == Value, Strategy.Value: ~Copyable {
            self.storage = unsafe Storage.make(
                value,
                Witness { source, destination in
                    guard unsafe destination == nil else {
                        preconditionFailure("Ownership.Box backing is shared but carries no clone strategy")
                    }
                    unsafe Strategy.drain(&source.pointee)
                    unsafe source.deinitialize(count: 1)
                }
            )
        }

        @inlinable
        public init<Strategy: Ownership.Clone>(_ value: consuming Value, strategy: Strategy.Type)
        where Strategy.Value == Value, Strategy.Value: ~Copyable {
            self.storage = unsafe Storage.make(
                value,
                Witness { source, destination in
                    if let destination = unsafe destination {
                        unsafe destination.initialize(to: Strategy.clone(source.pointee))
                    } else {
                        unsafe Strategy.drain(&source.pointee)
                        unsafe source.deinitialize(count: 1)
                    }
                }
            )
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
        self.init(value, strategy: Copy.self)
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
        storage = storage._separated()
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
        Ownership.Box(storage: storage._sibling(storage.value))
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
