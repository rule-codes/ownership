extension Ownership.Box where Value: ~Copyable {

    @usableFromInline
    internal struct Strategy {

        @usableFromInline
        internal let drain: @Sendable (inout Value) -> Void

        @usableFromInline
        internal let clone: (@Sendable (borrowing Value) -> Value)?

        @usableFromInline
        internal init(
            drain: @escaping @Sendable (inout Value) -> Void,
            clone: (@Sendable (borrowing Value) -> Value)?
        ) {
            self.drain = drain
            self.clone = clone
        }
    }
}
