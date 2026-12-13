public protocol __OwnershipBorrowProtocol: ~Copyable, ~Escapable {
    associatedtype Borrowed: ~Copyable, ~Escapable = Ownership.Borrow<Self>
}
