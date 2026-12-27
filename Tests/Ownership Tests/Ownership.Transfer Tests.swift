import Ownership
import Testing

@Suite

enum `Ownership.Transfer Tests` {}

extension `Ownership.Transfer Tests` {
    struct `Transfer wrappers preserve payloads reference identity and release behavior` {
    }
}

extension `Ownership.Transfer Tests`.`Transfer wrappers preserve payloads reference identity and release behavior` {
    @Suite struct `Outgoing value tokens expose the stored payload through copyable handles` {}

    @Suite struct `Incoming value tokens store payloads for optional consumption` {}

    @Suite struct `Outgoing retained transfers preserve object identity and release abandoned references` {}

    @Suite struct `Incoming retained transfers preserve object identity through optional consumption` {}

    @Suite struct `Composed incoming and outgoing transfers preserve channel payloads and identity` {}
}

extension `Ownership.Transfer Tests`.`Transfer wrappers preserve payloads reference identity and release behavior`.`Outgoing value tokens expose the stored payload through copyable handles` {
    @Test
    func `token take() retrieves the stored value`() {
        let outgoing = Ownership.Outgoing<Int>(42)
        let token = outgoing.token()
        #expect(token.take() == 42)
    }

    @Test
    func `token is Copyable — can be captured by multiple closures`() {
        let outgoing = Ownership.Outgoing<Int>(10)
        let token = outgoing.token()
        let captureA: () -> Void = { _ = token }
        let captureB: () -> Void = { _ = token }
        captureA()
        captureB()
        #expect(token.take() == 10)
    }

    @Test
    func `An outgoing value token preserves its struct payload`() {
        struct Payload: Equatable {
            var a: Int
            var b: Int
        }
        let outgoing = Ownership.Outgoing<Payload>(Payload(a: 1, b: 2))
        let token = outgoing.token()
        #expect(token.take() == Payload(a: 1, b: 2))
    }
}

extension `Ownership.Transfer Tests`.`Transfer wrappers preserve payloads reference identity and release behavior`.`Incoming value tokens store payloads for optional consumption` {
    @Test
    func `token.store(_) then consume() round-trips`() {
        let incoming = Ownership.Incoming<Int>()
        #expect(incoming.token.store(77) == nil)
        #expect(incoming.consume() == 77)
    }

    @Test
    func `token is Copyable`() {
        let incoming = Ownership.Incoming<Int>()
        let token = incoming.token
        let _: () -> Void = { _ = token }
        #expect(token.store(99) == nil)
        #expect(incoming.consume() == 99)
    }

    @Test
    func `consume() returns nil on an empty slot`() {
        let incoming = Ownership.Incoming<Int>()
        #expect(incoming.consume() == nil)
    }
}

extension `Ownership.Transfer Tests`.`Transfer wrappers preserve payloads reference identity and release behavior`
    .`Outgoing retained transfers preserve object identity and release abandoned references`
{
    @Test
    func `consume() returns the strong reference`() {
        final class Node {
            let id: Int
            init(_ id: Int) { self.id = id }
        }
        let node = Node(5)
        let outgoing = unsafe Ownership.Retained<Node>(node)
        let taken = outgoing.consume()
        #expect(taken.id == 5)
    }

    @Test
    func `An outgoing retained transfer preserves object identity`() {
        final class Marker {
            let tag: Int
            init(_ tag: Int) { self.tag = tag }
        }
        let marker = Marker(1)
        let outgoing = unsafe Ownership.Retained<Marker>(marker)
        let received = outgoing.consume()
        #expect(received === marker)
    }

    @Test
    func `abandoned Outgoing releases the retain (no leak)`() {
        final class Probe { init() {} }
        weak var weakProbe: Probe?
        do {
            let probe = Probe()
            weakProbe = probe

            unsafe _ = Ownership.Retained<Probe>(probe)
        }
        #expect(weakProbe == nil, "Outgoing dropped without consume must release the retain")
    }
}

extension `Ownership.Transfer Tests`.`Transfer wrappers preserve payloads reference identity and release behavior`.`Incoming retained transfers preserve object identity through optional consumption` {
    @Test
    func `token.store then consume round-trips an object`() {
        final class Service {
            let id: Int
            init(_ id: Int) { self.id = id }
        }
        let incoming = Ownership.Incoming<Service>()
        let token = incoming.token
        let refused = token.store(Service(42))
        #expect(refused === nil)
        let received = incoming.consume()
        #expect(received?.id == 42)
    }

    @Test
    func `consume() returns nil on an empty slot`() {
        final class Service { init() {} }
        let incoming = Ownership.Incoming<Service>()
        #expect(incoming.consume() == nil)
    }

    @Test
    func `An incoming retained transfer preserves object identity`() {
        final class Marker {
            let tag: Int
            init(_ tag: Int) { self.tag = tag }
        }
        let marker = Marker(7)
        let markerID = ObjectIdentifier(marker)
        let incoming = Ownership.Incoming<Marker>()

        let refused = incoming.token.store(marker)
        #expect(refused === nil)
        let received = incoming.consume()
        #expect(received.map(ObjectIdentifier.init) == markerID)
    }
}

extension `Ownership.Transfer Tests`.`Transfer wrappers preserve payloads reference identity and release behavior`.`Composed incoming and outgoing transfers preserve channel payloads and identity` {
    @Test
    func `Outgoing + Incoming together model a bidirectional channel`() {
        let request = Ownership.Outgoing<Int>(42)
        let reply = Ownership.Incoming<Int>()

        let requestToken = request.token()
        let replyToken = reply.token
        let received = requestToken.take()
        #expect(replyToken.store((received ?? 0) * 2) == nil)

        #expect(reply.consume() == 84)
    }

    @Test
    func `Retained.Incoming roundtrip preserves identity across threadless hand-off`() {
        final class Service {
            let id: Int
            init(_ id: Int) { self.id = id }
        }
        let incoming = Ownership.Incoming<Service>()
        let producerToken = incoming.token
        let expected = Service(1)
        let expectedID = ObjectIdentifier(expected)

        let refused = producerToken.store(expected)
        #expect(refused === nil)
        let got = incoming.consume()
        #expect(got.map(ObjectIdentifier.init) == expectedID)
    }
}

extension `Ownership.Transfer Tests` {
    @Suite
    struct `Tokens hand a value over once` {
        @Test
        func `a second take through any copy of an outgoing token gives nothing`() {
            let token = Ownership.Outgoing<Int>(1).token()
            let copy = token
            #expect(token.take() == 1)
            #expect(copy.take() == nil)
        }

        @Test
        func `a second store through an incoming token gives the value back`() {
            let incoming = Ownership.Incoming<Int>()
            #expect(incoming.token.store(1) == nil)
            #expect(incoming.token.store(2) == 2)
            #expect(incoming.consume() == 1)
        }

        @Test
        func `a store after the receiver consumed the value gives it back`() {
            let incoming = Ownership.Incoming<Int>()
            let token = incoming.token
            #expect(token.store(1) == nil)
            #expect(incoming.consume() == 1)
            #expect(token.store(2) == 2)
        }

        @Test
        func `the raw-pointer initializer of Retained adopts the retain it is given and adds none`() {
            final class Probe {}
            weak var weakProbe: Probe?
            do {
                let probe = Probe()
                weakProbe = probe
                let pointer = unsafe UnsafeRawPointer(Unmanaged.passRetained(probe).toOpaque())
                let retained = unsafe Ownership.Retained<Probe>(pointer)
                #expect(retained.consume() === probe)
            }
            #expect(weakProbe == nil)
        }
    }
}
