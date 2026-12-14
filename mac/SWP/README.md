# swp · laboratorio óptico para mac

abre [el proyecto](SWP.xcodeproj) y ejecuta el esquema `SWP` con swift 6 en macos 14 o posterior. para probar la interfaz sin sensores, pulsa **ver ejemplo**. el ejemplo es sintético.

## simulación usb

1. abre **usb** (⌘u) y selecciona **simulación**. no necesitas un esp32-s3, python ni abrir el patrón.
2. deja **contraste suficiente** y **rápido · 10×**. pulsa **simular las cuatro tomas**. cada una transfiere 6 000 bloques. el conjunto tarda unos 24 s en modo rápido o 4 min en tiempo real.
3. pulsa **analizar ensayo** para comprobar el resultado y explorar los mapas. **guardar** exporta un json con `synthetic: true`. puedes recuperarlo con **abrir informe**. cerrar el panel o reiniciar elimina los binarios temporales de la simulación.
4. para probar una interrupción, pulsa **cancelar** durante una toma y luego **simular tomas pendientes**. las tomas completas se conservan mientras el panel siga abierto.

también puedes simular una posición a la vez. cambiar el escenario afecta solo a las tomas pendientes. usa **reiniciar** para repetir desde cero.

| escenario | resultado esperado |
|---|---|
| contraste suficiente | las tres posiciones cumplen al analizar las cuatro tomas |
| contraste bajo | el informe falla el criterio óptico aunque la transferencia sea correcta |
| bloque corrupto | se rechaza el bloque por integridad |
| desconexión | la lectura se interrumpe sin guardar la toma parcial |
| sin respuesta | se agota la espera tras 3 s sin datos |

tras un error, selecciona **contraste suficiente** y repite la toma. el [simulador](Model/VirtualRig.swift) usa un pseudoterminal de macos y el mismo lector que la captura usb. los datos son sintéticos y no validan la electrónica ni la privacidad óptica.

## captura usb

1. revisa el [montaje](../../hardware/rig/wiring.md) y las [precauciones por destellos](../../docs/safety.md). la app no inicia el patrón. usa el esp32-s3 con el [firmware del banco](../../firmware/rig) y el conector usb nativo.
2. abre **usb** (⌘u). pulsa **actualizar** y selecciona el puerto `/dev/cu.usbmodem…` que corresponde al banco. el nombre del puerto no identifica el firmware. cierra otros lectores del puerto antes de comenzar.
3. selecciona una carpeta local en un volumen con soporte para enlaces físicos, por ejemplo apfs. usa una carpeta nueva por ensayo. si retomas uno, comprueba que las tomas existentes correspondan al mismo montaje.
4. con la sonda de señal tapada, pulsa **capturar 60 s** en `dark.bin`. destapa la sonda y realiza las tres tomas con el patrón a 0,8. mueve la sonda únicamente entre tomas. mantén fija la referencia.
5. cada toma termina después de 6 000 bloques, unos 60 segundos a la cadencia nominal. **cancelar** interrumpe la lectura. si se pierde la conexión, vuelve a conectar el banco, pulsa **actualizar** y repite la toma pendiente.
6. **en carpeta** indica que el nombre ya existe. la app conserva esos archivos. **analizar ensayo** verifica las cuatro capturas y abre el informe. para repetir una toma guardada, conserva el original fuera de la carpeta y pulsa **actualizar**.

la [prueba con puerto virtual](Tests/usb_checks.py) cubre recepción fragmentada, corrupción, desconexión, cancelación, espera agotada y destino existente. quedan por comprobar la conexión física y la repetibilidad óptica.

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

## comparar informes

abre un informe con una apertura evaluable y pulsa **comparar**. elige **abrir referencia** para cargar otro json o **usar ejemplo** para comparar con el ensayo sintético incluido. el informe abierto se conserva.

la tabla resta el contraste de referencia al actual en cada posición. usa la apertura seleccionada por el informe actual, independientemente del cursor del mapa. cuando la referencia tiene otra apertura, la app recalcula su contraste con los perfiles de fase. si faltan los perfiles y las aperturas difieren, se omite la diferencia. los criterios distintos generan una advertencia. un origen sin verificar no demuestra que haya una medición física.

**exportar csv** guarda una fila por posición con la apertura en ms, ambos contrastes, la diferencia y el origen declarado de cada informe. las últimas columnas indican si se pudo igualar la apertura y si coinciden los criterios. las celdas sin valor quedan vacías. el archivo usa utf-8, coma entre campos y punto decimal. conserva los json para volver a analizar los perfiles.

## mis gafas en 3d

elige **sol** (cristal 06), **transparentes** (aire 01), **redondas** (órbita 02) o **aviador** (horizonte 03). la app recuerda el modelo en el mac y conserva el perfil al cambiar de montura. retira las gafas del estuche y vuelve al exterior para cambiar de modelo. las variantes son visuales y comparten el corte conceptual de la patilla de cristal 06.

arrastra la montura para girarla o elige frente, lateral y arriba. el visor usa los contornos de cristal 06 con espesores y bisagras ilustrativos. la vista lateral abre las patillas si las gafas están fuera del estuche.

la demo arranca activa. pulsa **perfil** para alternar entre lectura, código y descanso. el tinte cambia con el perfil. el indicador naranja representa el micrófono simulado y el verde indica carga. guardar las gafas pliega las patillas y silencia el micrófono. desactivar la demo oculta los porcentajes. el visor no graba audio ni envía órdenes al hardware.

### estuche, componentes y datos

**patillas** anima las bisagras en secuencia. **guardar gafas** pliega la montura, la coloca dentro y cierra la tapa antes de iniciar la carga simulada. **retirar gafas** invierte la secuencia. con reducir movimiento de macos se muestra directamente el estado final.

**componentes** abre **vista general** con los cristales, el frontal, las bisagras y ambas patillas. la vista conserva el modelo exterior y el tinte elegidos. si las patillas ya están abiertas conserva el ángulo. mueve **separación** para ver las placas fuera de la montura o encajadas en ella. las guías indican su posición. se representa la misma placa en ambos lados para ilustrar la distribución.

elige placa, procesador, batería o micrófono para inspeccionar la patilla derecha. arrastra para girar, ajusta el aumento y pulsa **centrar** para recuperar el encuadre. la distribución y las inscripciones son conceptuales. las pistas no representan un circuito validado para fabricación.

**datos guardados** permite guardar el perfil de demostración en las preferencias locales del mac, olvidarlo o consultar un json exportado. el modelo se recuerda automáticamente. el perfil se conserva al pulsar guardar. no hay lectura de memoria física de las gafas.

## vincular gafas

en **mis gafas → vincular → simular**, elige una montura, pulsa **simular detección** y confirma el modelo. la guía muestra la montura elegida, los perfiles, el indicador de micrófono, la carga y el despiece. arrastra el modelo para girarlo. prueba **abrir patillas** y **restablecer vista** en el primer paso. **guía** permite repetirla sin conectar hardware. **mi vínculo → desconectar** libera el selector de modelos.

para el hardware, elige **bluetooth → buscar gafas** y autoriza bluetooth en macos. selecciona el identificador del dispositivo, verifica la montura detectada y confirma. la app recuerda localmente el identificador del periférico confirmado y lo marca como guardado en futuras búsquedas. olvidar la referencia local no elimina vínculos de macos. la demo no guarda identificadores bluetooth.

la conexión física requiere que las gafas implementen el [contrato ble](../../firmware/glasses/README.md). el esp32-s3 del banco usb no anuncia este servicio. los controles de la guía son simulaciones. la batería del estuche permanece sin lectura en el modo físico.
