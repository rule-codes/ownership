extension Ownership {

    @safe
    @frozen
    public struct Retained<T: AnyObject>: ~Copyable, Sendable {

        // SAFETY: the reference never changes after init and the type is noncopyable, so one owner moves it; both initializers are unsafe, and their caller keeps two threads from using the object at once.
        nonisolated(unsafe) internal let instance: T

        @unsafe
        public init(_ instance: T) {
            unsafe self.instance = instance
        }

        @unsafe
        public init(_ ptr: UnsafeRawPointer) {
            unsafe self.instance = Unmanaged<T>.fromOpaque(ptr).takeRetainedValue()
        }
    }
}

extension Ownership.Retained where T: Copyable {

    public consuming func consume() -> T {
        unsafe instance
    }
}
