# Política de seguridad

## Versiones compatibles

| Versión | Compatible |
|---------|------------|
| 1.0     | Sí         |

Solo se revisan vulnerabilidades en la versión más reciente publicada.

## Reportar una vulnerabilidad

**No abras un issue público** para reportar una vulnerabilidad.

Repórtala de forma privada con la función **Security > Report a vulnerability** (reporte privado de vulnerabilidades) de este repositorio en GitHub. Incluye:

- Descripción del problema y su impacto.
- Pasos para reproducirlo.
- Versión de iOS, versión de la app y, si aplica, modelo de iPhone o simulador.

> Nota para el mantenedor: la función de reporte privado debe estar activada en **Settings > Code security > Private vulnerability reporting**.

El mantenedor confirmará la recepción del reporte y coordinará con quien lo envió los siguientes pasos y, una vez corregido el problema, la publicación de los detalles.

## Alcance

Mandado es una app sin servidor. Estos son los puntos relevantes:

- **Clave de API de Anthropic.** La clave se guarda en el llavero del dispositivo con el atributo `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`, por lo que no se copia en respaldos ni se transfiere a otros dispositivos. Se envía solo a `api.anthropic.com` mediante HTTPS.
- **Datos de la lista.** La lista, el presupuesto, el tipo de cambio y el menú se guardan en el propio dispositivo (`Documents/lista.json` y `UserDefaults`). La app no envía estos datos a ningún servicio, salvo el contenido de la lista que se incluye en una petición cuando usas la pestaña Claude.
- **Sin backend propio.** No hay cuentas, bases de datos ni servicios que el proyecto opere.

Están fuera de alcance los problemas que dependen de un dispositivo comprometido o desbloqueado por un tercero, las fallas de iOS o de la API de Anthropic, y los cargos generados por el uso de una clave de API del propio usuario.
