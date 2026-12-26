extension Ownership {

    public typealias Clone = __OwnershipClone
}

public protocol __OwnershipClone<Value>: __OwnershipDrain where Value: ~Copyable {

    static func clone(_ value: borrowing Value) -> Value
}
