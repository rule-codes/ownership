public import Ownership

extension Ownership {

    public enum Laws {}
}

extension Ownership.Laws {

    public static func borrow<Value: Ownership.Borrow.`Protocol` & Equatable>(reads value: Value) -> Bool
    where Value.Borrowed == Ownership.Borrow<Value> {
        let borrowed = Ownership.Borrow<Value>(borrowing: value)
        return borrowed.value == value
    }

    public static func draining<Strategy: Ownership.Drain>(_: Strategy.Type, isFinalOn value: Strategy.Value) -> Bool
    where Strategy.Value: Equatable {
        var drained = value
        Strategy.drain(&drained)
        var again = drained
        Strategy.drain(&again)
        return again == drained
    }

    public static func cloning<Strategy: Ownership.Clone>(_: Strategy.Type, preserves value: Strategy.Value) -> Bool
    where Strategy.Value: Equatable {
        let cloned = Strategy.clone(value)
        return cloned == value
    }
}
