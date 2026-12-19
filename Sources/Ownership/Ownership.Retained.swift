extension Ownership {

    @safe
    @frozen
    // SAFETY: the retained pointer is immutable after init and the type is noncopyable, so the one owner that holds the retain moves it, and releases it once.
    public struct Retained<T: AnyObject>: ~Copyable, @unchecked Sendable {

        internal let raw: UnsafeMutableRawPointer

        @unsafe
        public init(_ instance: T) {
            unsafe self.raw = UnsafeMutableRawPointer(Unmanaged.passRetained(instance).toOpaque())
        }

        @unsafe
        public init(_ ptr: UnsafeRawPointer) {
            unsafe self.raw = UnsafeMutableRawPointer(mutating: ptr)
        }

        deinit {
            unsafe Unmanaged<T>.fromOpaque(UnsafeRawPointer(raw)).release()
        }
    }
}

extension Ownership.Retained where T: Copyable {

    public consuming func consume() -> T {
        let retained = unsafe Unmanaged<T>.fromOpaque(UnsafeRawPointer(raw)).takeRetainedValue()
        discard self
        return retained
    }
}
