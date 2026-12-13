extension Ownership {

    @safe
    @frozen
    // swift-linter:disable:next unchecked sendable without reason
    // REASON: the retained pointer is immutable after init and the type is noncopyable, so the one owner that holds the retain moves it, and releases it once.
    public struct Retained<T: AnyObject>: ~Copyable, @unchecked Sendable {

        internal let raw: UnsafeMutableRawPointer

        @unsafe
        public init(_ instance: T) {
            unsafe self.raw = UnsafeMutableRawPointer(Unmanaged.passRetained(instance).toOpaque())
        }

        @unsafe
        // swift-linter:disable:next unsafe pointer in public signature
        // REASON: the pointer is the point of this declaration: it borrows or erases memory that the caller owns.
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
