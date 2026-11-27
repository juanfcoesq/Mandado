# Registro de cambios

Todos los cambios notables de este proyecto se documentan en este archivo.

El formato se basa en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y el proyecto usa [versionado semántico](https://semver.org/lang/es/).

## [Unreleased]

Cambios desde el commit inicial, en orden cronológico ascendente. Todos los commits tienen fecha del 28 de noviembre de 2026. La versión de la app en el proyecto es `MARKETING_VERSION` 1.0, pero no hay una etiqueta de versión en el repositorio, así que estos cambios se agrupan aquí hasta que se publique una.

### Agregado

- Versión inicial de la app (commit `344e973`): lista de compras con captura en español, por ejemplo `2 huevos y espinaca a 1.99`, con catálogo de productos de ALDI Burwood; menú de 14 días; pestaña Guardar con la ubicación de cada producto y consejos de conservación; y pestaña Claude.
- Menú de 14 días que sigue el reloj del dispositivo, marca el día de hoy y permite sincronizarlo con el selector «Hoy es el día» (`59abc9a`).
- Menú editable por Claude, con la pestaña Claude que usa la clave de API del usuario guardada en el llavero (`7b95f62`).
- Deshacer al quitar un producto (`7b95f62`).
- Paquete de pruebas unitarias `MandadoTests` con esquema compartido (`bfd4283`).
- Capturas de la app para la documentación (`eaebfab`).

### Cambiado

- La hoja de edición de producto fue rediseñada (`39efa5e`).
- El ciclo de 14 días de la pestaña Menú cambió: el primer arranque toma el día 6 como día de hoy y el ciclo avanza con el reloj del dispositivo (`59abc9a`).
- Las pruebas del menú editable se integraron con la lógica de días (`6f96c3e`).

### Corregido

- Precios no finitos (como `inf` o `nan`) se descartan al capturarlos (`3a7ed8f`).
- Si el archivo de la lista no se puede leer, se respalda antes de sobrescribirlo (`3a7ed8f`).
- Ajustes de expresiones regulares y de accesibilidad, según la revisión de código (`3a7ed8f`).
- El precio de un producto ya existente se actualiza solo cuando llega uno explícito, al fusionar duplicados (`3a7ed8f`).
