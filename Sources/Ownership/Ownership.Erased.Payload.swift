extension Ownership.Erased {

    /// Sole owner of a stored erased box: dropping it destroys the payload.
    @safe
    internal struct Payload: ~Copyable {
        private var _raw: UnsafeMutableRawPointer?

        @unsafe
        internal init(_ raw: UnsafeMutableRawPointer) {
            unsafe (_raw = raw)
        }

        deinit {
            if let raw = unsafe _raw {
                unsafe Ownership.Erased.destroy(raw)
            }
        }
    }
}

extension Ownership.Erased.Payload {

    @unsafe
    internal consuming func consume<T>(_ type: T.Type) -> T {
        guard let raw = unsafe _raw else {
            preconditionFailure("Ownership.Erased.Payload: consumed without a stored box")
        }
        unsafe (_raw = nil)
        return unsafe Ownership.Erased.consume(raw)
    }
}
