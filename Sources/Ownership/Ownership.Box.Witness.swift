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

extension Ownership.Box.Witness where Value: ~Copyable {

    @inlinable
    internal static func draining<Strategy: Ownership.Drain>(_: Strategy.Type) -> Self
    where Strategy.Value == Value, Strategy.Value: ~Copyable {
        unsafe Self { source, destination in
            guard unsafe destination == nil else {
                preconditionFailure("Ownership.Box backing is shared but carries no clone strategy")
            }
            unsafe Strategy.drain(&source.pointee)
            unsafe source.deinitialize(count: 1)
        }
    }

    // SAFETY: the caller hands the strategy of its own box, so Strategy.Value is Value.
    @inlinable
    internal static func cloning<Strategy: Ownership.Clone>(_: Strategy.Type) -> Self
    where Strategy.Value: ~Copyable {
        unsafe Self { source, destination in
            let value = unsafe UnsafeMutableRawPointer(source).assumingMemoryBound(to: Strategy.Value.self)
            if let destination = unsafe destination {
                unsafe UnsafeMutableRawPointer(destination)
                    .assumingMemoryBound(to: Strategy.Value.self)
                    .initialize(to: Strategy.clone(value.pointee))
            } else {
                unsafe Strategy.drain(&value.pointee)
                unsafe value.deinitialize(count: 1)
            }
        }
    }
}
