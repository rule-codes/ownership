import Ownership
import Standard_Library_Extensions_Test_Support
import Testing

enum `Ownership.Borrow Tests` {}

extension `Ownership.Borrow Tests` {
    @Suite
    struct `Borrow wrappers preserve access to borrowed values` {
    }
}

extension `Ownership.Borrow Tests`.`Borrow wrappers preserve access to borrowed values` {
    @Suite struct `Borrow construction and repeated access preserve the source value` {}

    @Suite struct `Borrow wrappers preserve struct and class payloads within their lifetime` {}

    @Suite struct `Optional and nested borrow wrappers preserve value access` {}
}

extension `Ownership.Borrow Tests`.`Borrow wrappers preserve access to borrowed values`.`Borrow construction and repeated access preserve the source value` {
    @Test
    func `init(borrowing:) yields the borrowed value`() {
        let source = 42
        func peek(_ value: borrowing Int) -> Int {
            let ref = Ownership.Borrow(borrowing: value)
            return ref.value
        }
        #expect(peek(source) == 42)
    }

    @Test
    func `init(_:) from typed pointer yields the value`() {
        var source = 99
        withUnsafePointer(to: &source) { pointer in
            let ref = unsafe Ownership.Borrow(pointer)
            #expect(ref.value == 99)
        }
    }

    @Test
    func `value accessor returns same value on multiple reads`() {
        let source = 7
        func readTwice(_ value: borrowing Int) -> (Int, Int) {
            let ref = Ownership.Borrow(borrowing: value)
            return (ref.value, ref.value)
        }
        let (a, b) = readTwice(source)
        #expect(a == 7)
        #expect(b == 7)
    }
}

extension `Ownership.Borrow Tests`.`Borrow wrappers preserve access to borrowed values`.`Borrow wrappers preserve struct and class payloads within their lifetime` {
    @Test
    func `value accessor works with struct types`() {
        struct Point: Equatable {
            var x: Int
            var y: Int
        }
        let source = Point(x: 3, y: 4)
        func readX(_ value: borrowing Point) -> Int {
            let ref = Ownership.Borrow(borrowing: value)
            return ref.value.x
        }
        #expect(readX(source) == 3)
    }

    @Test
    func `Borrow is Copyable — fork within lifetime scope`() {
        let source = 100
        func forkAndReadBoth(_ value: borrowing Int) -> (Int, Int) {
            let a = Ownership.Borrow(borrowing: value)
            let b = a
            return (a.value, b.value)
        }
        let (x, y) = forkAndReadBoth(source)
        #expect(x == 100)
        #expect(y == 100)
    }

    @Test
    func `value accessor handles reference-type payload`() {

        final class Box {
            var contents: Int
            init(_ contents: Int) { self.contents = contents }
        }
        let box = Box(5)
        func readContents(_ value: borrowing Box) -> Int {
            let ref = Ownership.Borrow(borrowing: value)
            return ref.value.contents
        }
        #expect(readContents(box) == 5)
    }
}

extension `Ownership.Borrow Tests`.`Borrow wrappers preserve access to borrowed values`.`Optional and nested borrow wrappers preserve value access` {
    @Test
    func `Optional<Ownership.Borrow<Value>> expresses peek-style API`() {
        let value = 33
        func maybePeek(_ present: Bool, _ source: borrowing Int) -> Int? {
            guard present else { return nil }
            let ref = Ownership.Borrow(borrowing: source)
            return ref.value
        }
        #expect(maybePeek(true, value) == 33)
        #expect(maybePeek(false, value) == nil)
    }

    @Test
    func `nested Borrow accessors compose`() {
        struct Wrapper { var inner: Int }
        let source = Wrapper(inner: 17)
        func readInner(_ wrapper: borrowing Wrapper) -> Int {
            let outer = Ownership.Borrow(borrowing: wrapper)
            return outer.value.inner
        }
        #expect(readInner(source) == 17)
    }
}

extension `Ownership.Borrow Tests`.`Borrow wrappers preserve access to borrowed values` {
    @Test(.hang)
    func `a value that cannot be copied is borrowed where it is`() {
        struct Resource: ~Copyable {
            var id: Int
        }
        func read(_ resource: borrowing Resource) -> Int {
            let ref = Ownership.Borrow(borrowing: resource)
            return ref.value.id
        }
        let resource = Resource(id: 11)
        #expect(read(resource) == 11)
    }

    @Test
    func `a borrow made from a typed or a raw address reads what stands there`() {
        var source = 23
        withUnsafeMutablePointer(to: &source) { pointer in
            let owner = 0
            let typed = unsafe Ownership.Borrow(unsafeAddress: UnsafePointer(pointer), borrowing: owner)
            #expect(typed.value == 23)
            let raw = unsafe Ownership.Borrow<Int>(unsafeRawAddress: UnsafeRawPointer(pointer), borrowing: owner)
            unsafe pointer.pointee = 29
            #expect(raw.value == 29)
        }
    }
}
