extension Ownership.Erased {

    @safe
    // swift-linter:disable:next unchecked sendable without reason
    // REASON: the pointer is immutable after init; the caller who erases the memory owns it and its synchronisation, which is the point of this type.
    @frozen public struct Pointer: @unchecked Sendable {

        @unsafe
        // swift-linter:disable:next unsafe pointer in public signature
        // REASON: the pointer is the point of this declaration: it borrows or erases memory that the caller owns.
        public let raw: UnsafeMutableRawPointer

        @unsafe
        // swift-linter:disable:next unsafe pointer in public signature
        // REASON: the pointer is the point of this declaration: it borrows or erases memory that the caller owns.
        public init(_ raw: UnsafeMutableRawPointer) { unsafe self.raw = raw }
    }
}
