extension Ownership.Erased {

    @safe
    @frozen @usableFromInline package struct Header {

        @usableFromInline let destroyPayload: (UnsafeMutableRawPointer, Int) -> Void

        @usableFromInline let payloadOffset: Int

        @inlinable package init(
            payloadOffset: Int,
            destroyPayload: @escaping (UnsafeMutableRawPointer, Int) -> Void
        ) {
            self.payloadOffset = payloadOffset
            unsafe self.destroyPayload = destroyPayload
        }
    }
}
