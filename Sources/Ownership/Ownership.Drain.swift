extension Ownership {

    public typealias Drain = __OwnershipDrain
}

public protocol __OwnershipDrain<Value> {

    associatedtype Value: ~Copyable

    static func drain(_ value: inout Value)
}
