// swift-linter:disable:next unchecked sendable without reason
// REASON: Unique is noncopyable and owns its pointer alone, so the pointer moves with its single owner and the value it holds is Sendable.
extension Ownership.Unique: @unchecked Swift::Sendable where Value: ~Copyable & Swift::Sendable {}
