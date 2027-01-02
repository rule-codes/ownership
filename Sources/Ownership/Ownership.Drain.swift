extension Ownership {

    public protocol Drain<Value> {

        associatedtype Value: ~Copyable

        static func drain(_ value: inout Value)
    }
}
