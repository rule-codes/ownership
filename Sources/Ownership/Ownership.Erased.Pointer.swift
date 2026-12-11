extension Ownership.Erased {

    @safe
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
