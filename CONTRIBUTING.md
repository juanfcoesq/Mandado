# Cómo contribuir a Mandado

Gracias por tu interés en Mandado. Esta guía explica cómo preparar tu entorno, cómo nombrar ramas y mensajes, y qué esperamos de un pull request.

## Preparar el entorno

1. Instala **Xcode 27** o más reciente.
2. Clona el repositorio y entra a la carpeta:

   ```bash
   git clone https://github.com/juanfcoesq/Mandado.git
   cd Mandado
   ```

3. Abre `Mandado.xcodeproj`, elige el esquema **Mandado** y un simulador de iPhone (iOS 17 o superior).
4. Verifica que todo funcione corriendo las pruebas (ver más abajo).

El proyecto no tiene dependencias de terceros, así que no hace falta instalar nada más.

## Flujo de trabajo

1. Haz un fork o una rama desde `main`.
2. Crea una rama con un nombre descriptivo:
   - `feature/<tema>` para funcionalidades nuevas, por ejemplo `feature/exportar-lista`.
   - `fix/<tema>` para correcciones, por ejemplo `fix/precio-con-coma`.
   - `docs/<tema>` para documentación.
3. Haz cambios pequeños y enfocados. Un pull request debe resolver una sola cosa.
4. Corre las pruebas antes de abrir el pull request.
5. Abre el pull request contra `main` y completa la plantilla.

## Pruebas

Antes de pedir revisión, ejecuta:

```bash
xcodebuild test \
  -project Mandado.xcodeproj \
  -scheme Mandado \
  -destination 'platform=iOS Simulator,name=iPhone 14 Pro'
```

Todas las pruebas deben pasar. Si cambias el analizador de texto (`Catalog.parse`), el ciclo de días (`Store.cycleDay`) o los totales, agrega o actualiza pruebas en `MandadoTests/MandadoTests.swift`. Por ahora no hay pruebas de interfaz; si tu cambio afecta la interfaz, descríbelo con capturas.

## Estilo de código

Sigue el estilo que ya usa el repositorio:

- **SwiftUI** para toda la interfaz, con el estado en `Store` (`@Observable`) y los datos de vista con `@State`, `@Environment` o `@FocusState`, según corresponda.
- **Textos de la interfaz en español de México**, con tono de tú. Los nombres de funciones y variables pueden seguir la convención actual del código.
- **Cambios pequeños.** Evita reescribir archivos completos o mezclar refactorizaciones con funcionalidades.
- **Accesibilidad.** Agrega `accessibilityLabel` a los controles que solo tienen un ícono, como ya se hace en `ListaView.swift`.
- **Sin dependencias nuevas** sin discutirlo antes en un issue.
- **Sin datos sensibles.** Nunca subas claves de API, contraseñas ni archivos del llavero. La clave de Claude se guarda solo en el llavero del dispositivo.

## Mensajes de commit

El historial usa mensajes cortos en español, en infinitivo o en presente, que describen el cambio:

```text
Corrige precios no finitos al capturar un producto
Agrega capturas de la app para la documentación
Rediseña la hoja de edición de producto
```

- Primera línea de hasta unos 72 caracteres, sin punto final.
- Si hace falta contexto, deja una línea en blanco y explica el porqué en el cuerpo.

## Pull requests

- Describe qué cambia y por qué.
- Incluye **capturas** en modo claro y oscuro si cambias la interfaz.
- Indica cómo probaste el cambio (simulador, iPhone, pruebas).
- Completa la lista de verificación de la plantilla.
- Mantén la rama actualizada con `main` antes de pedir la revisión.

Un mantenedor revisará el pull request, puede pedir cambios y lo integrará cuando esté aprobado.

## Reportar problemas

- **Errores:** abre un issue con la plantilla de reporte de error.
- **Ideas:** abre un issue con la plantilla de solicitud de funcionalidad.
- **Vulnerabilidades de seguridad:** no las publiques en issues. Sigue [SECURITY.md](SECURITY.md).

## Código de conducta

Al participar aceptas el [Código de conducta](CODE_OF_CONDUCT.md).
