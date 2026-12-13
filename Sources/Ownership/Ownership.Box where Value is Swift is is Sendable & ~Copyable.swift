// swift-linter:disable:next unchecked sendable without reason
// REASON: Box is copy-on-write: every write goes through `unshare()` first, so a storage that two threads share is only read, and the value it holds is Sendable.
extension Ownership.Box: @unchecked Swift::Sendable where Value: Swift::Sendable & ~Copyable {}
