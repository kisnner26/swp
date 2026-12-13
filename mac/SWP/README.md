# swp · laboratorio óptico para mac

abre [el proyecto](SWP.xcodeproj) y ejecuta el esquema `SWP` con swift 6 en macos 14 o posterior. para probar la interfaz sin sensores, pulsa **ver ejemplo**. el ejemplo es sintético.

## analizar una carpeta

1. revisa las [precauciones por destellos](../../docs/safety.md) antes de usar el patrón. sigue el [montaje](../../hardware/rig/wiring.md) y las [instrucciones de captura por usb](../../tools/README.md).
2. reúne `top.bin`, `center.bin` y `bottom.bin` en una carpeta. usa tres tomas distintas con el patrón a 0,8. se recomiendan 60 segundos por posición. cada archivo debe ser local, sin enlaces simbólicos y de hasta 8 mib.
3. incluye `dark.bin` con la sonda de señal tapada. la app toma la mediana de ese canal. si ya mediste el nivel oscuro, activa la entrada manual e introduce el valor adc de 0 a 4095. en ese caso se omite `dark.bin`.
4. pulsa **nuevo ensayo** y **elegir carpeta**. si falla la lectura, revisa el archivo indicado antes de repetir la toma.

## interpretar los mapas

cada columna representa un inicio del ciclo y el ancho de la apertura aumenta hacia arriba. el amarillo indica contraste suficiente para la posición visible. el negro indica que falta un valor válido. mueve el cursor o los controles y compara las tres lecturas para el mismo intervalo. **restablecer** vuelve a la selección del analizador.

el análisis nativo exige contraste ≥ 0,60 en las tres posiciones con una apertura común de al menos 2,5 ms. una sola zona amarilla no acredita el ensayo. hay que comprobar aparte la duración, la procedencia de los datos y la repetibilidad física.

**guardar** exporta el informe original con los perfiles de fase si están disponibles. conserva los binarios para repetir el análisis. **abrir informe** también admite el `summary.json` de python, que solo contiene el resumen. el límite del json es 1 mib.

[contrato de datos](../../docs/architecture.md#contrato-de-datos) · [pruebas de integración](Tests/check.py)
