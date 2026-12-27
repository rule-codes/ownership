extension Ownership.Erased {

    @safe
    @frozen
    @usableFromInline
    internal struct Payload: ~Copyable {
        private let _raw: UnsafeMutableRawPointer

        @unsafe
        internal init(_ raw: UnsafeMutableRawPointer) {
            unsafe _raw = raw
        }

        deinit {
            unsafe Ownership.Erased.destroy(_raw)
        }
    }
}

extension Ownership.Erased.Payload {

    @unsafe
    internal consuming func release() -> UnsafeMutableRawPointer {
        let raw = unsafe _raw
        discard self
        return unsafe raw
    }

    @unsafe
    internal consuming func consume<T>(_ type: T.Type) -> T {
        unsafe Ownership.Erased.consume(release())
    }
}
