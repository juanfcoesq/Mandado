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
    @State private var bodyH: CGFloat = 420
    @State private var footH: CGFloat = 80
    @FocusState private var focused: Bool

    var body: some View {
        if let it = store.items.first(where: { $0.id == id }) {
            NavigationStack {
                ScrollView {
                    VStack(spacing: 20) {
                        hero(it)
                        totalBlock(it)
                        qtyRow(it)
                        priceRow(it)
                        if let tip = it.tip { tipCard(tip, st: it.st) }
                    }
                    .padding(.horizontal, 20).padding(.top, 24).padding(.bottom, 12)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { bodyH = $0 }
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    Button(role: .destructive) { dismiss(); store.remove(id) } label: {
                        Label("Quitar de la lista", systemImage: "trash").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered).controlSize(.large).tint(.red)
                    .padding(.horizontal, 20).padding(.vertical, 12)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { footH = $0 }
                }
                .toolbar(.hidden, for: .navigationBar)
                .toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Listo") { focused = false } } }
                .onAppear { price = it.price > 0 ? String(format: "%.2f", it.price) : "" }
            }
            .presentationDetents([.height(bodyH + footH), .large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(28)
            .presentationContentInteraction(.scrolls)
        }
    }

    private func hero(_ it: Item) -> some View {
        HStack(spacing: 14) {
            Text(Catalog.icon(it)).font(.system(size: 40)).frame(width: 68, height: 68)
                .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(it.title).font(.title3.weight(.semibold)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                if it.es != nil { Text(it.name).font(.footnote).foregroundStyle(.secondary).lineLimit(1) }
                if it.aldi == true {
                    Text("Precio ALDI").font(.caption2.weight(.bold)).foregroundStyle(Color.accentColor)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.accentColor.opacity(0.15), in: Capsule())
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private func totalBlock(_ it: Item) -> some View {
        VStack(spacing: 2) {
            Text(money(it.total) + " AUD")
                .font(.system(size: 40, weight: .bold, design: .rounded)).monospacedDigit()
                .minimumScaleFactor(0.5).lineLimit(1)
                .contentTransition(.numericText(value: it.total))
            Text(String(format: "$%.2f MXN", it.total * store.rate))
                .font(.subheadline).monospacedDigit().foregroundStyle(.secondary)
                .contentTransition(.numericText(value: it.total * store.rate))
        }
        .frame(maxWidth: .infinity).padding(.vertical, 16)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .animation(.snappy, value: it.total)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Total \(money(it.total)) dólares australianos")
    }

    private func qtyRow(_ it: Item) -> some View {
        let set = { (q: Int) in store.update(id) { $0.qty = min(99, max(1, q)) } }
        return HStack {
            Text("Cantidad").font(.headline)
            Spacer()
            HStack(spacing: 6) {
                Button { set(it.qty - 1) } label: { Image(systemName: "minus").frame(width: 44, height: 44) }
                    .disabled(it.qty <= 1).accessibilityLabel("Uno menos")
                Text("\(it.qty)").font(.title3.weight(.semibold)).monospacedDigit()
                    .contentTransition(.numericText(value: Double(it.qty))).frame(minWidth: 36)
                    .accessibilityLabel("Cantidad \(it.qty)")
                Button { set(it.qty + 1) } label: { Image(systemName: "plus").frame(width: 44, height: 44) }
                    .disabled(it.qty >= 99).accessibilityLabel("Uno más")
            }
            .buttonStyle(.bordered).buttonBorderShape(.circle).font(.title3.weight(.semibold))
            .animation(.snappy, value: it.qty)
            .sensoryFeedback(.selection, trigger: it.qty)
        }
    }

    private func priceRow(_ it: Item) -> some View {
        HStack {
            Text("Precio unitario").font(.headline)
            Spacer()
            TextField("0.00", text: $price).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                .focused($focused).font(.title3.weight(.medium)).monospacedDigit().frame(maxWidth: 110)
                .onChange(of: price) { _, v in
                    guard let n = v.isEmpty ? 0 : cleanPrice(v) else { return }
                    // opening the sheet fills the field: only a real edit clears the ALDI flag
                    store.update(id) { if n != ($0.price * 100).rounded() / 100 { $0.price = n; $0.aldi = false } }
                }
            Text("AUD").font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(Rectangle()).onTapGesture { focused = true }
    }

    private func tipCard(_ tip: String, st: String?) -> some View {
        let icon = st == "congelador" ? "snowflake" : st == "refri" ? "refrigerator" : "cabinet"
        return HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.title3).foregroundStyle(Color.accentColor).frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text("Al guardarlo").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Text(tip).font(.subheadline)
            }
            Spacer(minLength: 0)
        }
        .padding(14).background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
