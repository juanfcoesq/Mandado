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

    var planStart: Date = UserDefaults.standard.object(forKey: "planStart") as? Date ?? {
        let d = Calendar.current.startOfDay(for: .now); UserDefaults.standard.set(d, forKey: "planStart"); return d
    }() { didSet { UserDefaults.standard.set(Calendar.current.startOfDay(for: planStart), forKey: "planStart") } }
    /// 14 days of [am key, pm key]; Claude can reassign them.
    var days: [[String]] = {
        let d = UserDefaults.standard.array(forKey: "days") as? [[String]]
        return d?.count == 14 && d!.allSatisfy { $0.count == 2 } ? d! : Menu.days.map { [$0.0, $0.1] }
    }() { didSet { UserDefaults.standard.set(days, forKey: "days") } }
    /// Last removed item, kept ~6 s so the list can offer "Deshacer".
    var removed: Item?

    /// Day of the plan today (1...14), nil outside it.
    var today: Int? {
        let n = (Calendar.current.dateComponents([.day], from: planStart, to: Calendar.current.startOfDay(for: .now)).day ?? -1) + 1
        return (1...14).contains(n) ? n : nil
    }
    var planEnded: Bool {
        (Calendar.current.dateComponents([.day], from: planStart, to: Calendar.current.startOfDay(for: .now)).day ?? 0) >= 14
    }

    private let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("lista.json")

    init() {
        let saved = try? Data(contentsOf: file)
        if let d = saved, let a = try? JSONDecoder().decode([Item].self, from: d) {
            items = a
            return
        }
        if saved != nil { // unreadable user file: keep it before the next save overwrites it
            let bak = file.deletingLastPathComponent().appendingPathComponent("lista.bak.json")
            try? FileManager.default.removeItem(at: bak)
            try? FileManager.default.moveItem(at: file, to: bak)
        }
        if let u = Bundle.main.url(forResource: "seed", withExtension: "json"),
           let d = try? Data(contentsOf: u), let a = try? JSONDecoder().decode([Item].self, from: d) {
            items = a
        }
    }

    private func save() {
        do { try JSONEncoder().encode(items).write(to: file, options: .atomic) } catch {
            #if DEBUG
            print("Store.save falló:", error)
            #endif
        }
    }

    var listTotal: Double { items.reduce(0) { $0 + $1.total } }
    var cartTotal: Double { items.filter(\.done).reduce(0) { $0 + $1.total } }
    var sorted: [Item] { items.sorted { $0.ts < $1.ts } }

    func update(_ id: String, _ f: (inout Item) -> Void) {
        if let i = items.firstIndex(where: { $0.id == id }) { f(&items[i]) }
    }
    func remove(_ id: String) {
        guard let it = items.first(where: { $0.id == id }) else { return }
        items.removeAll { $0.id == id }
        removed = it
        Task { try? await Task.sleep(for: .seconds(6)); if removed?.id == id { removed = nil } }
    }
    /// Puts an item back with its original id and ts, so it returns to its place.
    func restore(_ item: Item) {
        if !items.contains(where: { $0.id == item.id }) { items.append(item) }
        removed = nil
    }

    /// Adds parsed items; a product already on the list gets its quantity summed instead of a duplicate row.
    @discardableResult
    func add(_ list: [Item]) -> [String] {
        list.map { it in
            if let same = findSame(it) {
                let q = same.qty + it.qty
                update(same.id) { $0.qty = q; if it.aldi == false && it.price > 0 { $0.price = it.price; $0.aldi = false } }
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

/// Price typed as text: nil if it is not a finite, non-negative number ("inf", "nan", "1e400").
func cleanPrice(_ s: String) -> Double? {
    guard let n = Double(s.replacingOccurrences(of: ",", with: ".")) else { return nil }
    let r = (n * 100).rounded() / 100
    return r.isFinite && r >= 0 ? r : nil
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
