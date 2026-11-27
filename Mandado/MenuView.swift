import SwiftUI

struct MenuView: View {
    @Environment(Store.self) private var store

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            List {
                Section {
                    Picker("Hoy es el día", selection: Binding(get: { store.today }, set: { store.setToday($0) })) {
                        ForEach(1...14, id: \.self) { Text("\($0)").tag($0) }
                    }
                }
                Section {
                    ForEach(Array(store.days.enumerated()), id: \.offset) { i, d in
                        let hoy = store.today == i + 1
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("Día \(i + 1)").font(.headline)
                                if hoy { Text("Hoy").font(.caption.weight(.semibold)).padding(.horizontal, 8).padding(.vertical, 2).background(.tint, in: Capsule()).foregroundStyle(.white) }
                            }
                            Label(Menu.meal(d[0]).name, systemImage: "sun.max").font(.subheadline)
                            Label(Menu.meal(d[1]).name, systemImage: "moon").font(.subheadline)
                        }
                        .padding(.vertical, 2)
                        .listRowBackground(hoy ? Color.accentColor.opacity(0.15) : nil)
                        .foregroundStyle(hoy ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel((hoy ? "Hoy, " : "") + "Día \(i + 1), mañana \(Menu.meal(d[0]).name), noche \(Menu.meal(d[1]).name)")
                        .accessibilityAddTraits(hoy ? .isSelected : [])
                        .id(i + 1)
                    }
                } footer: {
                    Text("Menú ligero: lácteos light, cereal alto en fibra, arroz integral en porción chica, sin miel ni crema de cacahuate. Cada día incluye tu taza de café con leche light, sin azúcar.")
                }
                recipes("Mañana", am: true)
                recipes("Noche", am: false)
            }
            .onAppear { proxy.scrollTo(store.today, anchor: .center) }
            .onChange(of: store.today) { _, t in withAnimation { proxy.scrollTo(t, anchor: .center) } }
            }
            .navigationTitle("Qué comer cada día")
        }
    }

    private func recipes(_ title: String, am: Bool) -> some View {
        Section(title) {
            ForEach(Menu.meals.filter { $0.1.am == am }, id: \.0) { k, m in
                DisclosureGroup {
                    ForEach(Array(m.steps.enumerated()), id: \.offset) { i, s in
                        HStack(alignment: .firstTextBaseline) { Text("\(i + 1).").foregroundStyle(.secondary).monospacedDigit(); Text(s) }
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(m.name).font(.headline)
                        Text(Menu.daysText(k, store.days) + " · " + m.meta).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}

struct GuardarView: View {
    @Environment(Store.self) private var store
    private let places = [("refri", "Refri", "Frío, entre 1 y 4 °C."), ("congelador", "Congelador", "Sácalo solo al usarlo."), ("alacena", "Alacena", "Lugar seco y sin sol.")]

    var body: some View {
        NavigationStack {
            List {
                ForEach(places, id: \.0) { k, name, note in
                    let rows = store.sorted.filter { $0.st == k }
                    if !rows.isEmpty {
                        Section {
                            ForEach(rows) { it in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(Catalog.icon(it) + "  " + it.title).font(.body.weight(.semibold))
                                    if let tip = it.tip { Text(tip).font(.subheadline).foregroundStyle(.secondary) }
                                }
                            }
                        } header: { Text(name) } footer: { Text(note) }
                    }
                }
                if !store.items.contains(where: { $0.st != nil }) {
                    Text("Aquí aparece dónde guardar cada cosa de tu lista.").foregroundStyle(.secondary)
                }
                Section {} footer: { Text("Lo que viene en lata o bolsa (frijoles, arroz) va al refri en un recipiente tapado una vez abierto.") }
            }
            .navigationTitle("Dónde va cada cosa")
        }
    }
}
