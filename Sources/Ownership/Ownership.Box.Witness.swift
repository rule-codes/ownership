extension Ownership.Box where Value: ~Copyable {

    // SAFETY: only Box.Storage calls the function, with its own payload as source and a new storage's as destination.
    @safe
    @frozen
    @usableFromInline
    internal struct Witness {

        @usableFromInline
        internal let run: (UnsafeMutablePointer<Value>, UnsafeMutablePointer<Value>?) -> Void

        @inlinable
        internal init(run: @escaping (UnsafeMutablePointer<Value>, UnsafeMutablePointer<Value>?) -> Void) {
            unsafe self.run = run
        }
    }
}
