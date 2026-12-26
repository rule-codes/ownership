extension Ownership.Box where Value: Copyable {

    @usableFromInline
    internal enum Copy: Ownership.Clone {}
}

extension Ownership.Box.Copy where Value: Copyable {

    @inlinable
    internal static func drain(_ value: inout Value) {}

    @inlinable
    internal static func clone(_ value: borrowing Value) -> Value {
        copy value
    }
}
