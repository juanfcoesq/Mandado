import XCTest
@testable import Mandado

final class ParserTests: XCTestCase {
    func testDigitAndWordQuantities() {
        XCTAssertEqual(Catalog.parse("agrega 2 huevos")[0].qty, 2)
        XCTAssertEqual(Catalog.parse("tres manzanas")[0].qty, 3)
        XCTAssertEqual(Catalog.parse("una leche")[0].qty, 1)
        XCTAssertEqual(Catalog.parse("huevos")[0].qty, 1)
    }

    func testSplitOnCommasAndY() {
        let r = Catalog.parse("Agrega 2 huevos, espinaca a 1.99 y papas")
        XCTAssertEqual(r.count, 3)
        XCTAssertTrue(r[0].name.hasPrefix("Free Range"))
        XCTAssertEqual(r[0].aldi, true)
        XCTAssertEqual(r[1].price, 1.99)
        XCTAssertEqual(r[1].aldi, false)
        XCTAssertEqual(r[2].cat, "Otros")
    }

    func testPrices() {
        XCTAssertEqual(Catalog.parse("leche 3 dólares con 50")[0].price, 3.5)
        XCTAssertEqual(Catalog.parse("leche a 4,20")[0].price, 4.2)
        // a bare trailing number is not a price: the catalog price stays
        let r = Catalog.parse("huevos 12")[0]
        XCTAssertEqual(r.price, 6.19)
        XCTAssertEqual(r.aldi, true)
    }

    func testNonFinitePriceIgnored() {
        for bad in ["inf", "nan", "1e400", "-5", "1e307"] { XCTAssertNil(cleanPrice(bad), bad) }
        XCTAssertEqual(cleanPrice("4,206"), 4.21)
    }

    func testUnicodeDigitsDoNotCrash() {
        _ = Catalog.parse("leche ٣ dólares con ٥٠")
        _ = Catalog.parse("٢ huevos a ٣.٥")
        _ = Catalog.parse("leche a ３.５")
    }

    func testClaudeAddKeepsAllParsedItems() {
        XCTAssertEqual(Claude.items(from: .init(es: "pan y queso", qty: 3, price: 9)).count, 2)
        let one = Claude.items(from: .init(es: "leche", qty: 3, price: 2))
        XCTAssertEqual(one[0].qty, 3)
        XCTAssertEqual(one[0].price, 2)
        XCTAssertEqual(Claude.items(from: .init(es: "leche", qty: 1, price: .infinity))[0].price, 3.55)
    }

    func testUnknownProduct() {
        let r = Catalog.parse("papas")[0]
        XCTAssertEqual(r.cat, "Otros")
        XCTAssertEqual(r.price, 0)
        XCTAssertEqual(r.title, "Papas")
        XCTAssertEqual(r.aldi, false)
    }

    func testFillerAndAccents() {
        XCTAssertEqual(Catalog.parse("Oye, agrégame plátano a mi lista por favor").first?.name, "Cavendish Bananas (kg)")
        XCTAssertEqual(Catalog.parse("añade café").first?.cat, "Despensa")
        XCTAssertEqual(Catalog.parse("jabón").first?.cat, "Hogar")
        XCTAssertTrue(Catalog.parse("").isEmpty)
    }
}

final class StoreTests: XCTestCase {
    private let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("lista.json")
    private var original: Data?
    private var store: Store!

    override func setUp() {
        original = try? Data(contentsOf: file)
        store = Store()
        store.items = []
    }

    override func tearDown() {
        if let original { try? original.write(to: file, options: .atomic) } else { try? FileManager.default.removeItem(at: file) }
    }

    func testAddMergesSameProduct() {
        store.add(Catalog.parse("2 huevos"))
        let msg = store.add(Catalog.parse("3 huevos"))
        XCTAssertEqual(store.items.count, 1)
        XCTAssertEqual(store.items[0].qty, 5)
        XCTAssertTrue(msg[0].hasPrefix("Sumado"))
    }

    func testMergeKeepsNewExplicitPrice() {
        store.add(Catalog.parse("huevos"))
        let msg = store.add(Catalog.parse("huevos a 7.5"))
        XCTAssertEqual(store.items.count, 1)
        XCTAssertEqual(store.items[0].price, 7.5)
        XCTAssertEqual(store.items[0].aldi, false)
        XCTAssertTrue(msg[0].hasPrefix("Sumado"))
    }

    func testAddNewProduct() {
        store.add(Catalog.parse("huevos"))
        let msg = store.add(Catalog.parse("leche"))
        XCTAssertEqual(store.items.count, 2)
        XCTAssertTrue(msg[0].hasPrefix("Agregado"))
    }

    func testTotals() {
        store.add([Item(name: "A", qty: 2, price: 1.5), Item(name: "B", qty: 1, price: 4)])
        XCTAssertEqual(store.listTotal, 7, accuracy: 0.001)
        XCTAssertEqual(store.cartTotal, 0)
        store.update(store.items[0].id) { $0.done = true }
        XCTAssertEqual(store.cartTotal, 3, accuracy: 0.001)
        store.remove(store.items[0].id)
        XCTAssertEqual(store.listTotal, 4, accuracy: 0.001)
    }

    func testPersistence() throws {
        store.add([Item(name: "Persist", qty: 2, price: 1)])
        let back = try JSONDecoder().decode([Item].self, from: Data(contentsOf: file))
        XCTAssertEqual(back, store.items)
    }
}

final class ModelTests: XCTestCase {
    func testItemJSONRoundTrip() throws {
        let it = Item(name: "X", es: "Equis", qty: 3, price: 2.5, cat: "Despensa", st: "alacena", tip: "t", aldi: true, done: true)
        let back = try JSONDecoder().decode(Item.self, from: JSONEncoder().encode(it))
        XCTAssertEqual(back, it)
    }

    func testIcons() {
        XCTAssertEqual(Catalog.icon(Item(name: "Free Range Eggs 700g (12)")), "🥚")
        XCTAssertEqual(Catalog.icon(Item(name: "whatever", es: "Leche")), "🥛")
        XCTAssertEqual(Catalog.icon(Item(name: "Zzz")), "🛒")
    }

    func testDaysText() {
        XCTAssertTrue(Menu.daysText("D1", Menu.days.map { [$0.0, $0.1] }).hasPrefix("Días 1"))
        XCTAssertTrue(Menu.daysText("C4", Menu.days.map { [$0.0, $0.1] }).contains(" y "))
    }
}
