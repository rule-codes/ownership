import Ownership
import Standard_Library_Extensions_Test_Support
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
        let refused = unsafe token.store(raw)
        #expect(unsafe refused == nil)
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
            let refused = unsafe incoming.token.store(raw)
            #expect(unsafe refused == nil)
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
            let refused = unsafe token.store(raw)
            #expect(unsafe refused == nil)
        }

        #expect(probe == nil)
    }

    @Test
    func `a second store gives the erased payload back undestroyed and keeps the first`() {
        let incoming = Ownership.Erased.Incoming()
        let first = unsafe Ownership.Erased.make(1)
        let second = unsafe Ownership.Erased.make(2)
        let address = UInt(bitPattern: second)
        let kept = unsafe incoming.token.store(first)
        #expect(unsafe kept == nil)
        guard let returned = unsafe incoming.token.store(second) else {
            Issue.record("Expected the second payload back")
            return
        }
        #expect(UInt(bitPattern: returned) == address)
        let two: Int = unsafe Ownership.Erased.consume(returned)
        #expect(two == 2)
        let one: Int? = unsafe incoming.consume(Int.self)
        #expect(one == 1)
    }

    @Test(.hang)
    func `an erased pointer carries the address across tasks and owns nothing`() async {
        let raw = unsafe Ownership.Erased.make(41)
        let pointer = unsafe Ownership.Erased.Pointer(raw)
        let payload: Int = await Task.detached {
            unsafe Ownership.Erased.consume(pointer.raw)
        }.value
        #expect(payload == 41)
    }
}
