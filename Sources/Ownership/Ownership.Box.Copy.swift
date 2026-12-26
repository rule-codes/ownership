extension Ownership.Box where Value: Copyable {

    @usableFromInline
    internal enum Copy: Ownership.Clone {

        @usableFromInline
        internal static func drain(_ value: inout Value) {}

        @usableFromInline
        internal static func clone(_ value: borrowing Value) -> Value {
            copy value
        }
    }
}
