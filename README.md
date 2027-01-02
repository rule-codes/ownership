# ownership

Use this package when you decide who owns a value, who may look at or change it, and how it moves to another owner or task.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/ownership", branch: "main")`
- `.product(name: "Ownership", package: "ownership")`
- `.product(name: "Ownership Test Support", package: "ownership")`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Ownership` (library)
- `Ownership Test Support` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Ownership

- `Ownership` (enum)
- `Ownership.Borrow` (struct)
- `Ownership.Borrow.Protocol` (typealias)
- `Ownership.Box` (struct)
- `Ownership.Clone` (typealias)
- `Ownership.Drain` (typealias)
- `Ownership.Erased` (enum)
- `Ownership.Erased.Incoming` (struct)
- `Ownership.Erased.Pointer` (struct)
- `Ownership.Erased.Token` (struct)
- `Ownership.Immutable` (class)
- `Ownership.Incoming` (struct)
- `Ownership.Incoming.Token` (struct)
- `Ownership.Inout` (struct)
- `Ownership.Latch` (class)
- `Ownership.Mutable` (class)
- `Ownership.Mutable.Unchecked` (struct)
- `Ownership.Outgoing` (struct)
- `Ownership.Outgoing.Token` (struct)
- `Ownership.Retained` (struct)
- `Ownership.Slot` (class)
- `Ownership.Unique` (struct)
- `Tagged.Borrowed` (typealias)

### Ownership_Test_Support

- `Ownership.Laws` (enum)

## Laws

- `Ownership.Laws.borrow(reads:)`
- `Ownership.Laws.cloning(_:preserves:)`
- `Ownership.Laws.draining(_:isFinalOn:)`
