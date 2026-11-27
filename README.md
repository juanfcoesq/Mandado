<p align="center">
  <img src="docs/assets/logo.png" alt="Ícono de Mandado" width="128">
</p>

<p align="center">
  <img src="docs/assets/banner.svg" alt="Mandado: lista del súper y menú de 14 días para iPhone" width="100%">
</p>

<p align="center">
  <strong>Lista del súper y menú de 14 días para iPhone, con precios de ALDI Burwood en AUD y conversión a MXN.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-17%2B-000000?logo=apple&logoColor=white" alt="iOS 17+">
  <img src="https://img.shields.io/badge/Swift-5-F05138?logo=swift&logoColor=white" alt="Swift 5">
  <img src="https://img.shields.io/badge/SwiftUI-Observation-0D96F6?logo=swift&logoColor=white" alt="SwiftUI">
  <img src="https://img.shields.io/badge/Xcode-27-147EFB?logo=xcode&logoColor=white" alt="Xcode 27">
  <img src="https://img.shields.io/badge/licencia-MIT-1F7F37" alt="Licencia MIT">
  <img src="https://img.shields.io/badge/pruebas-21%20pasando-30D158" alt="Pruebas: 21 pasando">
</p>

---

## Presentación

Mandado es una app nativa para iPhone que resuelve una necesidad concreta: hacer la lista del súper para dos semanas de un menú ligero, con dos comidas al día, sin tener que calcular precios ni cantidades a mano.

Escribes lo que necesitas en español, por ejemplo `2 huevos y espinaca a 1.99`, y la app:

- Entiende la cantidad, el precio y el producto.
- Busca el producto en un catálogo integrado con precios de los estantes de ALDI Burwood (noviembre de 2026).
- Muestra el total en dólares australianos (AUD), su equivalente en pesos mexicanos (MXN) y cuánto llevas comprado frente a tu presupuesto de dos semanas.

Todo se guarda en el propio iPhone. No hay cuentas, servidor ni sincronización.

> **Aviso:** los precios son de referencia. Mandado no está afiliada a ALDI ni a Anthropic.

## Características

- **Lista inteligente.** Agrega productos escribiendo en español, con cantidad y precio opcionales. Si un producto ya está en la lista, suma la cantidad en lugar de duplicar la fila.
- **Totales y progreso.** Encabezado con el total en AUD y en MXN, cuántos productos llevas marcados, el total de la lista y el presupuesto restante o excedido.
- **Edición rápida.** Toca un producto para cambiar cantidad y precio en una hoja con el dato de dónde guardarlo.
- **Quitar con deshacer.** Desliza o usa el botón para quitar un producto; durante unos segundos puedes deshacer.
- **Menú de 14 días.** El ciclo sigue la fecha del dispositivo, marca el día de hoy y permite volver a sincronizarlo con el selector «Hoy es el día». Cada receta incluye pasos.
- **Dónde guardar cada cosa.** La pestaña Guardar agrupa los productos por refrigerador, congelador y alacena, con consejos de conservación.
- **Asistente opcional con Claude.** Pegas tu propia clave de API de Anthropic y puedes pedir cambios en lenguaje natural: agregar o quitar productos, actualizar cantidades o reasignar recetas del menú.
- **Modo claro y oscuro.** Interfaz en SwiftUI que sigue la configuración del sistema.

## Capturas

| Lista | Producto | Menú |
|:---:|:---:|:---:|
| <img src="docs/screenshots/lista.png" alt="Pantalla Lista" width="220"> | <img src="docs/screenshots/producto.png" alt="Hoja de producto, modo claro" width="220"> | <img src="docs/screenshots/menu.png" alt="Pantalla Menú, modo claro" width="220"> |

| Producto (oscuro) | Menú (oscuro) | Guardar |
|:---:|:---:|:---:|
| <img src="docs/screenshots/producto-oscuro.png" alt="Hoja de producto, modo oscuro" width="220"> | <img src="docs/screenshots/menu-oscuro.png" alt="Pantalla Menú, modo oscuro" width="220"> | <img src="docs/screenshots/guardar.png" alt="Pantalla Guardar" width="220"> |

| Claude |
|:---:|
| <img src="docs/screenshots/claude.png" alt="Pantalla Claude para conectar la clave de API" width="220"> |

## Tecnologías

- **Lenguaje:** Swift 5.
- **Interfaz:** SwiftUI, con el macro `@Observable` (framework Observation) para el estado.
- **Pruebas:** XCTest, 21 pruebas unitarias.
- **Plataforma:** iOS 17.0 como mínimo, solo iPhone, en orientación vertical.
- **Dependencias de terceros:** ninguna.
- **Backend:** ninguno. La única comunicación externa es la llamada opcional a la API de Mensajes de Anthropic.

## Arquitectura

Mandado es una app de un solo target con capas simples. Las vistas leen y escriben en un único objeto `Store`, que persiste en archivos locales y preferencias del sistema.

| Archivo | Responsabilidad |
|---|---|
| `Mandado/MandadoApp.swift` | Punto de entrada. Define la `TabView` con las cuatro pestañas y refresca el reloj al volver a primer plano. |
| `Mandado/Store.swift` | Modelo `Item`, estado observable (`Store`), totales, ciclo de 14 días, fusión de productos repetidos, persistencia y utilidades de formato. |
| `Mandado/Catalog.swift` | Catálogo de productos de ALDI, analizador de texto en español (`Catalog.parse`), íconos y `Menu` (recetas y plan de 14 días por defecto). |
| `Mandado/ListaView.swift` | Pestaña Lista: campo de captura, filas por categoría, encabezado con totales y hoja de edición de producto. |
| `Mandado/MenuView.swift` | La pestaña Menú (`MenuView`), con el día de hoy resaltado, y la pestaña Guardar (`GuardarView`). |
| `Mandado/ClaudeView.swift` | Pestaña Claude. Incluye `Keychain` (guardado de la clave) y `Claude` (llamada a la API y aplicación de los cambios). |
| `Mandado/seed.json` | Lista inicial que se copia a la app la primera vez. |
| `MandadoTests/MandadoTests.swift` | Pruebas del analizador, del `Store`, del ciclo de días y del modelo. |

```mermaid
flowchart LR
    subgraph Vistas
        L[ListaView]
        M[MenuView y GuardarView]
        C[ClaudeView]
    end
    S[(Store<br/>@Observable)]
    CAT[Catalog<br/>y Menu]
    L --> S
    M --> S
    C --> S
    L --> CAT
    M --> CAT
    S --> J[(Documents/lista.json)]
    S --> U[(UserDefaults<br/>presupuesto, tipo de cambio,<br/>menú, fecha del ciclo)]
    S -. primera vez .-> SEED[(seed.json del bundle)]
    C --> K[(Llavero de iOS<br/>clave de API)]
    C --> API[API de Mensajes<br/>de Anthropic]
```

## Requisitos e instalación

- Mac con **Xcode 27** o más reciente, con el SDK de iOS 27.
- Un iPhone o un simulador con **iOS 17.0** o superior.
- Para instalar en tu iPhone, una cuenta de Apple (gratuita o de desarrollador).

Clona el repositorio:

```bash
git clone https://github.com/juanfcoesq/Mandado.git
cd Mandado
```

## Ejecutar localmente

1. Abre `Mandado.xcodeproj` en Xcode.
2. Elige el esquema **Mandado** y un simulador de iPhone, por ejemplo **iPhone 14 Pro**.
3. Presiona **Run** (`⌘R`).

Para correr las pruebas unitarias desde la terminal:

```bash
xcodebuild test \
  -project Mandado.xcodeproj \
  -scheme Mandado \
  -destination 'platform=iOS Simulator,name=iPhone 14 Pro'
```

En compilaciones de depuración, la app también ejecuta `Catalog.selfTest()` al arrancar para validar el analizador.

## Instalar en tu iPhone

1. Abre el proyecto en Xcode.
2. Ve a **Settings > Accounts** y agrega tu Apple ID.
3. En el target **Mandado**, abre **Signing & Capabilities** y elige tu **Team**.
4. Conecta tu iPhone, activa el **Modo de desarrollador** y presiona **Run**.
5. En el primer arranque, ve a **Ajustes > General > VPN y gestión de dispositivos** y confía en la app del desarrollador.

> Con una cuenta de Apple gratuita, la app caduca a los **7 días** y hay que volver a instalarla desde Xcode.

## Estructura de carpetas

```text
Mandado/
├── Mandado/                      Código de la app
│   ├── Assets.xcassets/          Ícono de la app y color de acento
│   ├── Catalog.swift
│   ├── ClaudeView.swift
│   ├── ListaView.swift
│   ├── MandadoApp.swift
│   ├── MenuView.swift
│   ├── Store.swift
│   └── seed.json
├── MandadoTests/
│   └── MandadoTests.swift        21 pruebas XCTest
├── Mandado.xcodeproj/            Proyecto y esquema compartido
├── tools/
│   └── make-app-icon.swift       Genera el ícono de la app (claro, oscuro y tintado)
├── docs/
│   ├── assets/                   Logo y banner del README
│   └── screenshots/              Capturas de la app
├── CHANGELOG.md
├── CODE_OF_CONDUCT.md
├── CONTRIBUTING.md
├── LICENSE
├── README.md
├── SECURITY.md
└── .github/                      Plantillas de issues y pull requests
```

## Ejemplos de uso

En la pestaña **Lista**, escribe en el campo y presiona **Agregar**. Estos son ejemplos que el analizador entiende:

| Lo que escribes | Lo que hace la app |
|---|---|
| `2 huevos y espinaca a 1.99` | Agrega 2 docenas de huevos con el precio de ALDI y espinaca a $1.99. |
| `agrega 2 huevos, espinaca a 1.99 y papas` | Agrega tres productos. «Papas» no está en el catálogo, así que se agrega sin precio. |
| `leche 3 dólares con 50` | Agrega leche a $3.50 AUD. |
| `tres yogur` | Agrega 3 unidades de yogur con el precio de ALDI. |

Si escribes un producto que ya está en la lista, la app suma la cantidad. Si el texto no se entiende, el campo muestra una sugerencia.

## Roadmap

Ideas posibles para versiones futuras. No hay fechas comprometidas.

- Sincronizar la lista entre dispositivos o con una versión web.
- Verificar de extremo a extremo la pestaña Claude con la API en uso.
- Agregar pruebas de interfaz (UI tests).
- Ofrecer localización a idiomas distintos del español.

## Contribuir

Las contribuciones son bienvenidas. Antes de empezar, lee [CONTRIBUTING.md](CONTRIBUTING.md) y el [Código de conducta](CODE_OF_CONDUCT.md).

## Seguridad

Si encuentras una vulnerabilidad, no abras un issue público. Repórtala de forma privada siguiendo las instrucciones de [SECURITY.md](SECURITY.md).

## Licencia y créditos

Mandado se distribuye bajo la [licencia MIT](LICENSE). Copyright (c) 2026 Juan Fco Esq.

- Precios de referencia de los estantes de ALDI Burwood, noviembre de 2026. Mandado no está afiliada a ALDI.
- La pestaña Claude usa la API de Anthropic. Mandado no está afiliada a Anthropic. Cada mensaje se cobra a la cuenta de API del usuario.
- Ícono y capturas: propiedad del autor del proyecto. El ícono se genera con `swift tools/make-app-icon.swift Mandado/Assets.xcassets/AppIcon.appiconset`.
