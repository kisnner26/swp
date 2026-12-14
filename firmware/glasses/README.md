# identidad de las gafas · contrato ble propuesto

el cliente de macos reconoce este contrato. el firmware de las gafas y la verificación física siguen pendientes.

| elemento | valor |
|---|---|
| servicio anunciado por el periférico | `6AA8A64F-70D3-4848-8182-38DD7EAC0100` |
| característica de identidad | `6AA8A64F-70D3-4848-8182-38DD7EAC0101` |
| formato | siete bytes ascii exactos, sin terminador ni salto de línea |
| batería opcional de gafas | servicio `180F`, característica `2A19`, lectura y notificaciones, un byte de 0 a 100 |

| código | modelo |
|---|---|
| `SWP-C06` | cristal 06 · sol |
| `SWP-A01` | aire 01 · transparentes |
| `SWP-O02` | órbita 02 · redondas |
| `SWP-H03` | horizonte 03 · aviador |

el cliente solo inicia la búsqueda por acción del usuario. elige el dispositivo por su identificador local y lee el modelo antes de confirmar. el nombre anunciado nunca decide la montura. para solicitar emparejamiento del sistema, el periférico deberá exigir una lectura cifrada de identidad. la confirmación visual de la app por sí sola no autentica el dispositivo ni garantiza un vínculo cifrado.

validar con hardware los permisos de lectura, el emparejamiento de macos, la interrupción del enlace y las notificaciones de batería. no se envían instrucciones de captura, audio ni control óptico.
