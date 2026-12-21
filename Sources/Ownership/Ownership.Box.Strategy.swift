extension Ownership.Box where Value: ~Copyable {

    /// How a box drains its value at the end and clones it when shared: the header of its storage.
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
