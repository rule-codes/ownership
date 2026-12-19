extension Ownership.Erased {

    @safe
    // SAFETY: the pointer is immutable after init; the caller who erases the memory owns it and its synchronisation, which is the point of this type.
    @frozen public struct Pointer: @unchecked Sendable {

        @unsafe
        public let raw: UnsafeMutableRawPointer

        @unsafe
        public init(_ raw: UnsafeMutableRawPointer) { unsafe self.raw = raw }
    }
}
