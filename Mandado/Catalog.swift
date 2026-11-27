import Foundation

/// Spoken Spanish word -> ALDI product, shelf price (aldi.com.au, Nov 2026), aisle, where it is stored
struct Product { let re: Regex<AnyRegexOutput>; let name: String; let price: Double; let cat: Int; let st: String? }

enum Catalog {
    static let all: [Product] = [
        ("huevo", "Free Range Eggs 700g (12)", 6.19, 0, "refri"), ("yogur|yoghurt|yogurt", "Lyttos Light Greek Style Natural Yogurt 1kg", 3.89, 0, "refri"),
        ("leche", "Farmdale Light Milk 2L", 3.55, 0, "refri"), ("cottage|requeson", "Westacre Cottage Cheese 500g", 5.99, 0, "refri"),
        ("pollo", "Berg Roast Chicken Breast Slices 2x100g", 6.49, 0, "refri"), ("platano|banana", "Cavendish Bananas (kg)", 4.49, 1, "alacena"),
        ("fresa", "Strawberries 250g", 2.79, 1, "refri"), ("mora|berries|frutos rojos", "Frozen Mixed Berries 500g", 5.99, 1, "congelador"),
        ("arandano|blueberr", "Blueberries 170g", 3.79, 1, "refri"), ("mandarina", "Mandarins 1kg", 2.99, 1, "refri"), ("manzana", "Apples 1kg", 6.49, 1, "refri"),
        ("aguacate", "Hass Avocado", 2.79, 1, "alacena"), ("tomate|jitomate", "Cherry Tomatoes 250g", 2.69, 1, "refri"), ("espinaca", "Baby Spinach 120g", 1.99, 1, "refri"),
        ("\\bpan\\b", "Bakers Life Wholemeal Bread 650g", 2.59, 2, "alacena"), ("avena", "Rolled Oats 750g", 1.49, 3, "alacena"),
        ("papel", "Confidence Toilet Paper 3 Ply 24 Pack", 8.39, 4, nil), ("jabon|detergente|ropa", "Almat Laundry Liquid 2L", 1.99, 4, nil),
        ("salvado|bran", "Goldenvale Just Bran 530g", 2.99, 3, "alacena"), ("cereal|weet|trigo", "Hillcrest Wheat Biscuits 1.12kg", 5.09, 3, "alacena"),
        ("cacahuate|mani\\b", "Bramwells Smooth Peanut Butter 500g", 2.99, 3, "alacena"), ("miel", "Bramwells Mixed Blossom Honey 375g", 2.99, 3, "alacena"),
        ("arroz", "Imperial Grain Microwave Brown Rice Cups 2x125g", 1.99, 3, "alacena"), ("cafe", "Alcafe Aroma Classic Instant Coffee 200g", 6.39, 3, "alacena"),
        ("frijol", "Corale Baked Beans 420g", 1.09, 3, "alacena"),
    ].map { Product(re: re($0.0), name: $0.1, price: $0.2, cat: $0.3, st: $0.4) }

    static func match(_ key: String) -> Product? { all.first { $0.re.matches(key) } }

    static let icons: [(Regex<AnyRegexOutput>, String)] = [
        ("\\begg|huevo", "🥚"), ("yogur|yoghurt", "🍨"), ("peanut|cacahuate|\\bmani\\b", "🥜"), ("milk|leche", "🥛"), ("cheese|queso|cottage|requeson", "🧀"),
        ("chicken|pollo", "🍗"), ("tuna|atun|salmon|pescado", "🐟"), ("\\bham\\b|jamon|bacon|tocino", "🥓"), ("beef|carne|steak", "🥩"), ("banana|platano", "🍌"),
        ("strawberr|fresa", "🍓"), ("berries|blueberr|mora|arandano|frutos rojos", "🫐"), ("mandarin|orange|naranja", "🍊"), ("apple|manzana", "🍎"), ("avocado|aguacate", "🥑"),
        ("beans|frijol", "🫘"), ("tomat|jitomate", "🍅"), ("spinach|espinaca|lettuce|lechuga", "🥬"), ("lemon|limon", "🍋"), ("onion|cebolla", "🧅"), ("potato|\\bpapa", "🥔"),
        ("bread|\\bpan\\b|tortilla|wrap", "🍞"), ("oats|avena", "🌾"), ("biscuits|cereal|granola|muesli", "🥣"), ("honey|miel", "🍯"), ("\\brice\\b|arroz", "🍚"), ("pasta|espagueti", "🍝"),
        ("butter|mantequilla", "🧈"), ("coffee|cafe", "☕"), ("juice|jugo", "🧃"), ("water|agua\\b", "💧"), ("salsa|chile|sauce", "🌶️"), ("chocolate", "🍫"), ("cookie|galleta", "🍪"),
        ("toilet|papel", "🧻"), ("laundry|ropa|detergente", "🧺"), ("soap|jabon", "🧼"),
    ].map { (re($0.0), $0.1) }

    static func icon(_ it: Item) -> String {
        let k = plain(it.name + " " + (it.es ?? ""))
        return icons.first { $0.0.matches(k) }?.1 ?? "🛒"
    }

    static let nums: [(String, Int)] = [("un", 1), ("una", 1), ("uno", 1), ("dos", 2), ("tres", 3), ("cuatro", 4), ("cinco", 5), ("seis", 6), ("siete", 7), ("ocho", 8), ("nueve", 9), ("diez", 10), ("doce", 12)]

    /// "agrega 2 huevos, espinaca a 1.99 y leche" -> three items with quantity, price and the ALDI product filled in
    static func parse(_ text: String) -> [Item] {
        var t = text.lowercased().replacing(re("[¿?¡!«»\"]"), with: " ").replacing(re("\\.(?![0-9])"), with: " ").trimmingCharacters(in: .whitespaces)
        t = t.replacing(re("^(alexa|oye|hola|por favor)[ ,]+"), with: "")
            .replacing(re("^(agr[eé]ga(r|me|le)?|a[ñn][aá]de(me)?|a[ñn]adir|pon(me)?|poner|compra(r)?|necesito|quiero|apunta|anota)\\s+"), with: "")
            .replacing(re("\\s+(a|en) (la|mi) lista.*$"), with: "").replacing(re("\\s+por favor$"), with: "")
        return t.split(separator: re("\\s*,\\s*(?![0-9])|\\s+y\\s+|\\s+tambi[eé]n\\s+")).compactMap { part in
            var p = String(part).trimmingCharacters(in: .whitespaces).replacing(re("^(agr[eé]ga|a[ñn]ade|pon|compra)\\s+"), with: "")
            if p.isEmpty { return nil }
            var price: Double? = nil, qty = 1
            if let m = p.firstMatch(of: re("\\s+(?:a|de|por|en|cuesta)?\\s*\\$?\\s*([0-9]+)\\s*d[oó]lares?\\s+con\\s+([0-9]{1,2})\\s*(centavos)?$")),
               let d = m.output[1].substring, let c = m.output[2].substring,
               let dd = Double(d), let cc = Double(c) {
                price = dd + cc / 100; p = String(p[..<m.range.lowerBound])
            } else if let m = p.firstMatch(of: re("\\s+(?:(a|de|por|en|cuesta)\\s+)?(\\$)?\\s*([0-9]+(?:[.,][0-9]{1,2})?)\\s*(d[oó]lares?|aud|australianos)?$")),
                      let n = m.output[3].substring {
                // a bare trailing number ("huevos 12") is not a price; a word, $ or decimals make it one
                if m.output[1].substring != nil || m.output[2].substring != nil || m.output[4].substring != nil || n.contains(where: { $0 == "." || $0 == "," }) {
                    price = Double(n.replacingOccurrences(of: ",", with: ".")); p = String(p[..<m.range.lowerBound])
                }
            }
            if let m = p.firstMatch(of: re("^([0-9]+)\\s+")), let n = m.output[1].substring {
                qty = Int(n) ?? 1; p = String(p[m.range.upperBound...])
            } else if let w = nums.first(where: { p.hasPrefix($0.0 + " ") }) {
                qty = w.1; p = String(p.dropFirst(w.0.count + 1))
            }
            p = p.replacing(re("^(de|del|la|el|los|las)\\s+"), with: "").trimmingCharacters(in: .whitespaces)
            if p.isEmpty { return nil }
            let es = p.prefix(1).uppercased() + p.dropFirst()
            if let hit = match(plain(es)) {
                return Item(name: hit.name, es: es, qty: max(1, qty), price: price ?? hit.price, cat: CATS[hit.cat], st: hit.st, aldi: price == nil)
            }
            return Item(name: es, qty: max(1, qty), price: price ?? 0, cat: "Otros", aldi: false)
        }
    }

    static func selfTest() {
        let a = parse("Agrega 2 huevos, espinaca a 1.99 y papas")
        assert(a.count == 3, "parse: three items")
        assert(a[0].qty == 2 && a[0].name.hasPrefix("Free Range"), "parse: quantity + catalog")
        assert(a[1].price == 1.99 && a[1].aldi == false, "parse: spoken price wins")
        assert(a[2].cat == "Otros" && a[2].price == 0, "parse: unknown product has no price")
        assert(parse("leche 3 dólares con 50")[0].price == 3.5, "parse: dólares con centavos")
    }
}

struct Meal { let am: Bool; let name: String; let meta: String; let steps: [String] }

enum Menu {
    static let meals: [(String, Meal)] = [
        ("D1", Meal(am: true, name: "Parfait de yogur con cereal y fruta", meta: "2 min · ensucia 1 vaso", steps: ["En un vaso pon ⅓ de taza de cereal de salvado.", "Encima ¾ de taza (200 g) de yogur griego light.", "Termina con fresas o moras y otra cucharada de cereal para que cruja."])),
        ("D2", Meal(am: true, name: "Omelette en taza con espinaca y tomate", meta: "3 min · ensucia 1 taza", steps: ["Bate 3 huevos en una taza grande con sal y un puño de espinaca picada.", "Agrega 4 tomates cherry partidos. Microondas 45 s, mueve, y otros 45 s.", "Acompaña con 1 pan integral tostado y una mandarina."])),
        ("D3", Meal(am: true, name: "Avena con manzana al microondas", meta: "3 min · ensucia 1 tazón", steps: ["En un tazón grande: ½ taza de avena y 1 taza de leche light.", "Microondas 2 min, vigilando que no se derrame.", "Agrega una manzana picada y 2 cucharadas de yogur light para sumar proteína."])),
        ("C1", Meal(am: false, name: "Cereal con leche, plátano y fresas", meta: "1 min · ensucia 1 tazón", steps: ["2 galletas de trigo y 2 cucharadas de cereal de salvado en un tazón.", "Leche light fría.", "Medio plátano en rodajas y unas fresas o moras."])),
        ("C2", Meal(am: false, name: "Sándwich de pollo con aguacate", meta: "3 min · ensucia 1 plato", steps: ["Abre un sobre de pechuga de pollo rebanada (100 g).", "Ponlo entre 2 panes integrales con espinaca y un cuarto de aguacate.", "Tomates cherry a un lado."])),
        ("C3", Meal(am: false, name: "Bowl de arroz integral con frijoles y tomate", meta: "3 min · ensucia 1 tazón", steps: ["Un vasito de arroz integral (125 g) al microondas, 60 s. Vacíalo en un tazón.", "Agrega media lata de frijoles y caliéntalo todo 40 s más.", "Tomates cherry partidos encima. La otra media lata, tapada al refri."])),
        ("C4", Meal(am: false, name: "Cottage con fruta y cereal crujiente", meta: "2 min · ensucia 1 tazón", steps: ["Sirve ¾ de taza de queso cottage en un tazón.", "Agrega fresas o moras y media manzana picada.", "Espolvorea 2 cucharadas de cereal de salvado."])),
        ("C5", Meal(am: false, name: "Tostadas de frijoles con tomate", meta: "4 min · ensucia 1 plato", steps: ["Tuesta 2 panes integrales.", "Calienta media lata de frijoles 40 s en microondas y ponla encima.", "Tomates cherry partidos y un poco de espinaca."])),
    ]
    static let days: [(String, String)] = [("D1", "C2"), ("D2", "C1"), ("D3", "C3"), ("D1", "C4"), ("D2", "C5"), ("D3", "C2"), ("D1", "C3"), ("D2", "C1"), ("D3", "C4"), ("D1", "C2"), ("D2", "C5"), ("D3", "C3"), ("D1", "C1"), ("D2", "C3")]
    static func meal(_ k: String) -> Meal { meals.first { $0.0 == k }!.1 }
    static func daysText(_ k: String, _ days: [[String]]) -> String {
        let ds = days.enumerated().filter { $0.element.contains(k) }.map { String($0.offset + 1) }
        return ds.count > 1 ? "Días " + ds.dropLast().joined(separator: ", ") + " y " + ds.last! : "Día " + (ds.first ?? "")
    }
}
