extension Ownership {

    public protocol Clone<Value>: Ownership.Drain where Value: ~Copyable {

        static func clone(_ value: borrowing Value) -> Value
    }
}
