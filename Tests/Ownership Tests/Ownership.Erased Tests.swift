import Ownership
import Testing

enum `Ownership.Erased Tests` {}

extension `Ownership.Erased Tests` {
    @Suite
    struct `Erased transfers preserve boxed payloads and destruction` {
    }
}

extension `Ownership.Erased Tests`.`Erased transfers preserve boxed payloads and destruction` {
    @Suite struct `Erased outgoing transfers consume or destroy their boxed payload` {}

    @Suite struct `Erased incoming transfers store boxed payloads for optional consumption` {}
}

extension `Ownership.Erased Tests`.`Erased transfers preserve boxed payloads and destruction`.`Erased outgoing transfers consume or destroy their boxed payload` {
    @Test
    func `make then consume round-trips a struct payload`() {
        struct Payload: Equatable {
            var a: Int
            var b: Int
        }
        let raw = unsafe Ownership.Erased.make(Payload(a: 3, b: 4))
        let payload: Payload = unsafe Ownership.Erased.consume(raw)
        #expect(payload == Payload(a: 3, b: 4))
    }

    @Test
    func `destroy runs the payload destructor and deallocates`() {
        final class Sentinel {}
        weak var probe: Sentinel?
        do {
            let sentinel = Sentinel()
            probe = sentinel
            let raw = unsafe Ownership.Erased.make(sentinel)
            unsafe Ownership.Erased.destroy(raw)
        }

        #expect(probe == nil)
    }
}

extension `Ownership.Erased Tests`.`Erased transfers preserve boxed payloads and destruction`.`Erased incoming transfers store boxed payloads for optional consumption` {
    @Test
    func `token.store then consume round-trips a boxed struct`() {
        struct Payload: Equatable {
            var a: Int
            var b: Int
        }
        let incoming = Ownership.Erased.Incoming()
        let token = incoming.token
        let raw = unsafe Ownership.Erased.make(Payload(a: 1, b: 2))
        unsafe token.store(raw)
        let payload: Payload? = unsafe incoming.consume(Payload.self)
        #expect(payload == Payload(a: 1, b: 2))
    }

    @Test
    func `consume() returns nil on an empty slot`() {
        let incoming = Ownership.Erased.Incoming()
        let value: Int? = unsafe incoming.consume(Int.self)
        #expect(value == nil)
    }

    @Test
    func `dropping an incoming transfer that holds a stored payload destroys it`() {
        final class Sentinel: Sendable {}
        weak var probe: Sentinel?
        do {
            let sentinel = Sentinel()
            probe = sentinel
            let incoming = Ownership.Erased.Incoming()
            let raw = unsafe Ownership.Erased.make(sentinel)
            unsafe incoming.token.store(raw)
            _ = consume incoming
        }

        #expect(probe == nil)
    }

    @Test
    func `a payload stored through a token that outlives its incoming transfer is destroyed`() {
        final class Sentinel: Sendable {}
        weak var probe: Sentinel?
        do {
            let sentinel = Sentinel()
            probe = sentinel
            let token = Ownership.Erased.Incoming().token
            let raw = unsafe Ownership.Erased.make(sentinel)
            unsafe token.store(raw)
        }

        #expect(probe == nil)
    }

    @Test(.timeLimit(.minutes(1)))
    func `an erased pointer carries the address across tasks and owns nothing`() async {
        let raw = unsafe Ownership.Erased.make(41)
        let pointer = unsafe Ownership.Erased.Pointer(raw)
        let payload: Int = await Task.detached {
            unsafe Ownership.Erased.consume(pointer.raw)
        }.value
        #expect(payload == 41)
    }
}
