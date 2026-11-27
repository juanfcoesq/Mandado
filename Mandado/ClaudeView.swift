import SwiftUI
import Security

/// The API key lives only in this phone's Keychain.
enum Keychain {
    private static let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "mandado.anthropic"]
    static func get() -> String? {
        var r: AnyObject?
        guard SecItemCopyMatching(q.merging([kSecReturnData as String: true]) { $1 } as CFDictionary, &r) == errSecSuccess, let d = r as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }
    static func set(_ v: String?) {
        SecItemDelete(q as CFDictionary)
        if let v, !v.isEmpty {
            SecItemAdd(q.merging([kSecValueData as String: Data(v.utf8), kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]) { $1 } as CFDictionary, nil)
        }
    }
}

struct ClaudeView: View {
    @Environment(Store.self) private var store
    @State private var hasKey = Keychain.get() != nil
    @State private var keyDraft = ""
    @State private var ask = ""
    @State private var busy = false
    @State private var log: [(q: String, a: String)] = []
    private let chips = ["Cambia las cenas de la semana 2 por algo distinto", "Ya se me acabó la leche, agrégala", "Quita lo que ya no necesito para la semana 2"]

    var body: some View {
        NavigationStack {
            Form {
                if hasKey {
                    Section {
                        TextField("Ej. Agrega pollo y quita la miel", text: $ask, axis: .vertical).lineLimit(3...6)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack { ForEach(chips, id: \.self) { c in Button(c) { ask = c }.buttonStyle(.bordered).font(.footnote) } }
                        }
                        Button { Task { await send() } } label: {
                            HStack { Text(busy ? "Pensando…" : "Enviar a Claude"); if busy { Spacer(); ProgressView() } }
                        }
                        .disabled(busy || ask.trimmingCharacters(in: .whitespaces).isEmpty)
                    } footer: {
                        Text("Claude ve tu lista y puede agregar, quitar o cambiar productos. Te dice qué hizo.")
                    }
                    ForEach(Array(log.enumerated().reversed()), id: \.offset) { _, e in
                        Section { Text(e.a) } header: { Text(e.q).textCase(nil) }
                    }
                    Section {
                        Button("Borrar la clave de este iPhone", role: .destructive) { Keychain.set(nil); hasKey = false }
                    }
                } else {
                    Section {
                        SecureField("Clave de API de Anthropic", text: $keyDraft).autocorrectionDisabled().textInputAutocapitalization(.never)
                        Button("Guardar clave") { Keychain.set(keyDraft.trimmingCharacters(in: .whitespacesAndNewlines)); keyDraft = ""; hasKey = Keychain.get() != nil }
                            .disabled(keyDraft.isEmpty)
                    } header: {
                        Text("Conectar a Claude")
                    } footer: {
                        Text("Crea una clave en platform.claude.com, en API Keys, y pégala aquí. Se guarda solo en el llavero de este iPhone. Cada mensaje se cobra a esa cuenta, normalmente unos centavos.")
                    }
                }
            }
            .navigationTitle("Pídele a Claude")
        }
    }

    private func send() async {
        let q = ask.trimmingCharacters(in: .whitespacesAndNewlines)
        busy = true; defer { busy = false }
        do {
            let r = try await Claude.ask(q, store: store)
            log.append((q, r)); ask = ""
        } catch {
            log.append((q, "No se pudo: \(error.localizedDescription)"))
        }
    }
}

enum Claude {
    struct Fail: LocalizedError { let errorDescription: String? }

    struct Plan: Decodable {
        struct Add: Decodable { let es: String; let qty: Int; let price: Double? }
        struct Change: Decodable { let id: String; let qty: Int?; let price: Double?; let done: Bool? }
        struct Day: Decodable { let day: Int; let am: String?; let pm: String? }
        let reply: String; let add: [Add]; let update: [Change]; let remove: [String]; let menu: [Day]
    }

    static let system = """
    Eres el asistente de una lista del súper para ALDI Burwood (Australia): 14 días, 2 comidas al día, menú ligero. \
    Recibes la lista actual en JSON y un pedido en español. Decide los cambios: \
    "add" para productos nuevos (es = nombre en español, como lo diría la persona, p. ej. "Leche"; price en AUD o null para usar el precio de ALDI), \
    "update" para cambiar cantidad, precio o marcado de productos existentes por su id (null en lo que no cambie), "remove" con ids a quitar. \
    También puedes cambiar el menú con "menu": una entrada por cada día que cambie (day 1 a 14), con am (desayuno, clave D*) y/o pm (cena, clave C*), null en lo que no cambie. \
    Solo puedes reasignar recetas existentes del catálogo que recibes, por su clave; no puedes inventar recetas nuevas. Si piden algo que no está en el catálogo, dilo en "reply". \
    Si cambias el menú, agrega o quita de la lista lo que haga falta. "menu" es [] si no cambia nada. \
    "reply" es una o dos frases cortas en español, de tú, que dicen qué hiciste. No inventes productos que no se piden.
    """

    static let amKeys = Menu.meals.filter { $0.1.am }.map(\.0)
    static let pmKeys = Menu.meals.filter { !$0.1.am }.map(\.0)

    static let schema: [String: Any] = {
        let n: (String) -> [String: Any] = { ["type": [$0, "null"]] }
        return ["type": "object", "additionalProperties": false, "required": ["reply", "add", "update", "remove", "menu"], "properties": [
            "reply": ["type": "string"],
            "add": ["type": "array", "items": ["type": "object", "additionalProperties": false, "required": ["es", "qty", "price"],
                                               "properties": ["es": ["type": "string"], "qty": ["type": "integer"], "price": n("number")]]],
            "update": ["type": "array", "items": ["type": "object", "additionalProperties": false, "required": ["id", "qty", "price", "done"],
                                                  "properties": ["id": ["type": "string"], "qty": n("integer"), "price": n("number"), "done": n("boolean")]]],
            "remove": ["type": "array", "items": ["type": "string"]],
            "menu": ["type": "array", "items": ["type": "object", "additionalProperties": false, "required": ["day", "am", "pm"], "properties": [
                "day": ["type": "integer"],
                "am": ["type": ["string", "null"], "enum": amKeys + [NSNull()]],
                "pm": ["type": ["string", "null"], "enum": pmKeys + [NSNull()]],
            ]]],
        ]]
    }()

    @MainActor
    static func ask(_ text: String, store: Store) async throws -> String {
        guard let key = Keychain.get() else { throw Fail(errorDescription: "falta la clave de API.") }
        let list = store.sorted.map { ["id": $0.id, "es": $0.title, "name": $0.name, "qty": $0.qty, "price": $0.price, "cat": $0.cat, "done": $0.done] as [String: Any] }
        let listJSON = String(data: try JSONSerialization.data(withJSONObject: list), encoding: .utf8) ?? "[]"
        let catalog = Menu.meals.map { ["key": $0.0, "name": $0.1.name, "slot": $0.1.am ? "am" : "pm"] }
        let menuJSON = String(data: try JSONSerialization.data(withJSONObject: ["catalog": catalog, "days": store.days]), encoding: .utf8) ?? "{}"
        let body: [String: Any] = [
            "model": "claude-opus-5-5",
            "max_tokens": 16000,
            "fallbacks": "default",
            "output_config": ["effort": "low", "format": ["type": "json_schema", "schema": schema]],
            "system": system,
            "messages": [["role": "user", "content": "Lista actual:\n\(listJSON)\n\nMenú (días = [am, pm] del día 1 al 14):\n\(menuJSON)\n\nPedido: \(text)"]],
        ]
        var req = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        req.httpMethod = "POST"; req.timeoutInterval = 120
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.setValue(key, forHTTPHeaderField: "x-api-key")
        req.setValue("2026-10-21", forHTTPHeaderField: "anthropic-version")
        req.setValue("server-side-fallback-2026-07-01", forHTTPHeaderField: "anthropic-beta")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else {
            let msg = (json["error"] as? [String: Any])?["message"] as? String ?? "error \(code)"
            throw Fail(errorDescription: code == 401 ? "la clave de API no es válida." : msg)
        }
        if json["stop_reason"] as? String == "refusal" { return "Claude no quiso hacer ese cambio. Pruébalo con otras palabras." }
        guard let txt = (json["content"] as? [[String: Any]])?.first(where: { $0["type"] as? String == "text" })?["text"] as? String,
              let plan = try? JSONDecoder().decode(Plan.self, from: Data(txt.utf8)) else {
            throw Fail(errorDescription: "la respuesta llegó incompleta.")
        }
        apply(plan, to: store)
        return plan.reply
    }

    /// All items parsed from one "add"; qty and price from Claude only apply when it parsed exactly one.
    static func items(from a: Plan.Add) -> [Item] {
        var list = Catalog.parse(a.es)
        if list.count == 1 {
            list[0].qty = max(1, a.qty)
            if let pr = a.price, pr.isFinite, pr > 0 { list[0].price = pr; list[0].aldi = false }
        }
        return list
    }

    @MainActor
    static func apply(_ p: Plan, to store: Store) {
        withAnimation {
            store.add(p.add.flatMap(items(from:)))
            for c in p.update {
                store.update(c.id) {
                    if let q = c.qty { $0.qty = max(1, q) }
                    if let pr = c.price, pr.isFinite { $0.price = max(0, pr); $0.aldi = false }
                    if let d = c.done { $0.done = d }
                }
            }
            p.remove.forEach(store.remove)
            for d in p.menu where (1...14).contains(d.day) {
                if let a = d.am, amKeys.contains(a) { store.days[d.day - 1][0] = a }
                if let c = d.pm, pmKeys.contains(c) { store.days[d.day - 1][1] = c }
            }
        }
    }
}
