import Foundation
import Observation

let CATS = ["Proteína y lácteos", "Frutas y verduras", "Panadería", "Despensa", "Hogar", "Otros"]

struct Item: Codable, Identifiable, Equatable {
    var id: String = UUID().uuidString
    var name: String
    var es: String?
    var qty: Int = 1
    var price: Double = 0
    var cat: String = "Otros"
    var st: String?
    var tip: String?
    var aldi: Bool? = false
    var done: Bool = false
    var ts: Double = Date().timeIntervalSince1970 * 1000

    var title: String { es ?? name }
    var total: Double { price * Double(max(1, qty)) }
    var section: String { CATS.contains(cat) ? cat : "Otros" }
}

@Observable
final class Store {
    var items: [Item] = [] { didSet { save() } }
    var budget: Double = UserDefaults.standard.double(forKey: "budget") { didSet { UserDefaults.standard.set(budget, forKey: "budget") } }
    var rate: Double = { let r = UserDefaults.standard.double(forKey: "rate"); return r > 0 ? r : 13.06 }() {
        didSet { if rate > 0 { UserDefaults.standard.set(rate, forKey: "rate") } }
    }

    private let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("lista.json")

    init() {
        if let d = try? Data(contentsOf: file), let a = try? JSONDecoder().decode([Item].self, from: d) {
            items = a
        } else if let u = Bundle.main.url(forResource: "seed", withExtension: "json"),
                  let d = try? Data(contentsOf: u), let a = try? JSONDecoder().decode([Item].self, from: d) {
            items = a
        }
    }

    private func save() {
        guard let d = try? JSONEncoder().encode(items) else { return }
        try? d.write(to: file, options: .atomic)
    }

    var listTotal: Double { items.reduce(0) { $0 + $1.total } }
    var cartTotal: Double { items.filter(\.done).reduce(0) { $0 + $1.total } }
    var sorted: [Item] { items.sorted { $0.ts < $1.ts } }

    func update(_ id: String, _ f: (inout Item) -> Void) {
        if let i = items.firstIndex(where: { $0.id == id }) { f(&items[i]) }
    }
    func remove(_ id: String) { items.removeAll { $0.id == id } }

    /// Adds parsed items; a product already on the list gets its quantity summed instead of a duplicate row.
    @discardableResult
    func add(_ list: [Item]) -> [String] {
        list.map { it in
            if let same = findSame(it) {
                let q = same.qty + it.qty
                update(same.id) { $0.qty = q }
                return "Sumado: \(same.title), ahora \(q)"
            }
            items.append(it)
            return "Agregado: " + (it.qty > 1 ? "\(it.qty) × " : "") + it.title + (it.price > 0 ? "" : " (sin precio)")
        }
    }

    func findSame(_ it: Item) -> Item? {
        if let e = items.first(where: { plain($0.name) == plain(it.name) }) { return e }
        guard let hit = Catalog.match(plain(it.es ?? it.name)) else { return nil }
        // Spanish name first: "berries" inside "Strawberries" must not pull «moras» onto the strawberries
        let es = items.filter { hit.re.matches(plain($0.es ?? "")) }
        let cands = es.isEmpty ? items.filter { hit.re.matches(plain($0.name)) } : es
        let brand = plain(hit.name).split(separator: " ").first.map(String.init)
        return cands.first { plain($0.name).split(separator: " ").first.map(String.init) == brand } ?? cands.first
    }
}

func plain(_ s: String) -> String { s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es")).lowercased() }
func money(_ v: Double) -> String { String(format: "$%.2f", v) }
func mxn(_ v: Double) -> String {
    let f = NumberFormatter(); f.numberStyle = .decimal; f.maximumFractionDigits = 0; f.locale = Locale(identifier: "es_MX")
    return "$" + (f.string(from: NSNumber(value: v)) ?? "0") + " MXN"
}

extension Regex where Output == AnyRegexOutput {
    func matches(_ s: String) -> Bool { s.firstMatch(of: self) != nil }
}
func re(_ p: String) -> Regex<AnyRegexOutput> { try! Regex(p) }
