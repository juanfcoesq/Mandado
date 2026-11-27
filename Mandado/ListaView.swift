import SwiftUI

struct ListaView: View {
    @Environment(Store.self) private var store
    @State private var text = ""
    @State private var editing: Item?
    @State private var toast: String?
    @FocusState private var typing: Bool

    var body: some View {
        @Bindable var store = store
        let todo = store.sorted.filter { !$0.done }, got = store.sorted.filter(\.done)
        List {
            Section {
                HStack {
                    TextField("Ej.: espinaca a 1.99", text: $text)
                        .focused($typing).submitLabel(.done).onSubmit(add)
                    Button("Agregar", action: add).buttonStyle(.borderedProminent).disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            } header: {
                Text("ALDI Burwood · 14 días · 2 comidas al día")
            } footer: {
                if let toast { Text(toast).foregroundStyle(.tint) }
                else { Text("Escribe el producto, con cantidad y precio si quieres. Para dictar, usa el micrófono del teclado.") }
            }

            if store.items.isEmpty {
                Text("La lista está vacía. Agrega productos arriba.").foregroundStyle(.secondary)
            } else if todo.isEmpty {
                Text("Ya tienes todo en el carrito.").foregroundStyle(.secondary)
            }
            ForEach(CATS, id: \.self) { cat in
                let rows = todo.filter { $0.section == cat }
                if !rows.isEmpty {
                    Section(cat) { ForEach(rows) { row($0) } }
                }
            }
            if !got.isEmpty {
                Section {
                    ForEach(got) { row($0) }
                } header: {
                    HStack {
                        Text("Comprado · \(got.count)")
                        Spacer()
                        Button("Desmarcar todo") { withAnimation { got.forEach { g in store.update(g.id) { $0.done = false } } } }
                            .font(.footnote).textCase(nil)
                    }
                }
            }

            Section {
                LabeledContent("Presupuesto, 2 semanas") { HStack {
                    TextField("Sin límite", value: Binding<Double?>(get: { store.budget > 0 ? store.budget : nil }, set: { store.budget = max(0, $0 ?? 0) }), format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(minWidth: 110)
                    Text("AUD").foregroundStyle(.secondary)
                } }
                LabeledContent("Tipo de cambio: 1 AUD =") { HStack {
                    TextField("13.06", value: $store.rate, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(minWidth: 90)
                    Text("MXN").foregroundStyle(.secondary)
                } }
            } footer: {
                Text("Los precios salen de aldi.com.au (noviembre 2026), salvo los que cambies a mano. El precio final es el del estante. Los plátanos se cobran por kilo.")
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .top, spacing: 0) { Header() }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let r = store.removed {
                HStack {
                    Text("Quitaste \(r.title).").lineLimit(1)
                    Spacer()
                    Button("Deshacer") { withAnimation { store.restore(r) } }.fontWeight(.semibold)
                }
                .padding().background(.bar).transition(.move(edge: .bottom))
            }
        }
        .animation(.snappy, value: store.removed)
        .onChange(of: toast) { _, t in if let t { AccessibilityNotification.Announcement(t).post() } }
        .sheet(item: $editing) { EditSheet(id: $0.id) }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Listo") { typing = false } }
        }
    }

    private func row(_ it: Item) -> some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.snappy) { store.update(it.id) { $0.done.toggle() } }
            } label: {
                Image(systemName: it.done ? "checkmark.circle.fill" : "circle").font(.title2)
                    .foregroundStyle(it.done ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
            }
            .buttonStyle(.plain)
            .accessibilityLabel((it.done ? "Regresar a la lista: " : "Marcar como comprado: ") + it.title)
            .sensoryFeedback(.selection, trigger: it.done)

            Button { editing = it } label: {
                HStack(spacing: 10) {
                    Text(Catalog.icon(it)).font(.title3).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text((it.qty > 1 ? "\(it.qty)× " : "") + it.title).strikethrough(it.done).foregroundStyle(it.done ? .secondary : .primary)
                        if let es = it.es, es != it.name { Text(it.name).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
                    }
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 2) {
                        if it.price > 0 {
                            Text(money(it.total)).monospacedDigit().contentTransition(.numericText())
                            Text(String(format: "$%.2f MXN", it.total * store.rate)).font(.caption).foregroundStyle(.secondary).monospacedDigit()
                        } else {
                            Text("Sin precio").font(.caption.weight(.semibold)).padding(.horizontal, 8).padding(.vertical, 3)
                                .background(.orange.opacity(0.4), in: Capsule()).foregroundStyle(.primary)
                        }
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Cambia cantidad o precio")
        }
        .swipeActions {
            Button(role: .destructive) { withAnimation { store.remove(it.id) } } label: { Label("Quitar", systemImage: "trash") }
        }
    }

    private func add() {
        let list = Catalog.parse(text)
        guard !list.isEmpty else { toast = "No entendí qué agregar. Prueba: «2 huevos y leche»."; return }
        withAnimation { toast = store.add(list).joined(separator: " · ") }
        text = ""
        Task { try? await Task.sleep(for: .seconds(6)); withAnimation { toast = nil } }
    }
}

/// What he pays at the register, plus how the whole list fits the budget
struct Header: View {
    @Environment(Store.self) private var store
    var body: some View {
        let aud = store.listTotal, cart = store.cartTotal, got = store.items.filter(\.done).count
        let shopping = got > 0, shown = shopping ? cart : aud, nop = store.items.filter { $0.price <= 0 }.count
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(money(shown)).font(.system(.largeTitle, design: .rounded).weight(.bold)).monospacedDigit().contentTransition(.numericText(value: shown)).lineLimit(1).minimumScaleFactor(0.5)
                Text(shopping ? "AUD en carrito" : "AUD en la lista").font(.subheadline).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
                Spacer()
                Text(mxn(shown * store.rate)).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.5).monospacedDigit().foregroundStyle(.secondary)
            }
            HStack {
                if !store.items.isEmpty {
                    Text("\(got) de \(store.items.count)" + (shopping ? " · lista \(money(aud))" : "") + (nop > 0 ? " + \(nop) sin precio" : ""))
                }
                Spacer()
                if store.budget > 0 {
                    let left = store.budget - aud
                    Text((left < 0 ? "Lista: te pasas " : "Lista: quedan ") + money(abs(left)) + " de " + money(store.budget).replacingOccurrences(of: ".00", with: ""))
                        .foregroundStyle(left < 0 ? .red : .secondary)
                }
            }
            .font(.footnote).monospacedDigit().foregroundStyle(.secondary)
            ProgressView(value: aud > 0 ? min(1, cart / aud) : 0)
                .tint(store.budget > 0 && cart > store.budget ? .red : .accentColor)
                .accessibilityLabel("Progreso del carrito")
                .accessibilityValue("\(Int((aud > 0 ? min(1, cart / aud) : 0) * 100)) por ciento")
        }
        .padding(.horizontal).padding(.top, 8).padding(.bottom, 10)
        .background(.bar)
        .animation(.snappy, value: shown)
    }
}

struct EditSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let id: String
    @State private var price = ""

    var body: some View {
        if let it = store.items.first(where: { $0.id == id }) {
            NavigationStack {
                Form {
                    Section {
                        Stepper("Cantidad: \(it.qty)", value: Binding(get: { it.qty }, set: { q in store.update(id) { $0.qty = max(1, q) } }), in: 1...99)
                        LabeledContent("Precio unitario") { HStack {
                            TextField("0.00", text: $price).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                                .onChange(of: price) { _, v in
                                    guard let n = v.isEmpty ? 0 : cleanPrice(v) else { return }
                                    // opening the sheet fills the field: only a real edit clears the ALDI flag
                                    store.update(id) { if n != ($0.price * 100).rounded() / 100 { $0.price = n; $0.aldi = false } }
                                }
                            Text("AUD").foregroundStyle(.secondary)
                        } }
                        LabeledContent("Total", value: money(it.total) + " · " + String(format: "$%.2f MXN", it.total * store.rate))
                    } footer: {
                        if it.aldi == true { Text("Precio ALDI de aldi.com.au.") }
                        else if it.es != nil { Text(it.name) }
                    }
                    if let tip = it.tip { Section("Al guardarlo") { Text(tip) } }
                    Section {
                        Button("Quitar de la lista", role: .destructive) { dismiss(); store.remove(id) }
                    }
                }
                .navigationTitle(it.title).navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { dismiss() } } }
                .onAppear { price = it.price > 0 ? String(format: "%.2f", it.price) : "" }
            }
            .presentationDetents([.medium, .large])
        }
    }
}
