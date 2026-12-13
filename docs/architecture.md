# swp · arquitectura y gate 0

[banco](#banco-de-medición) · [datos](#contrato-de-datos) · [sincronía](#sincronía-de-las-gafas) · [voz](#voz-y-permisos) · [mecánica](#integración-mecánica)

## alcance del sistema

el banco de fase 0 mide si una misma apertura puede recuperar contraste en toda la pantalla. la app de mac analiza las capturas y permite explorar los mapas de contraste. las gafas, el dictado y los accesorios siguen en diseño.

![diagrama de interfaces entre mac, gafas y estuche](planos/r06/08-sistema.svg)

| componente | responsabilidad | si se pierde el enlace |
|---|---|---|
| gafas | sincronizar los obturadores, seleccionar perfiles con la rueda y activar el micrófono de contacto al mantener pulsado el botón | indicar pérdida de sincronía y detener el dictado |
| app complementaria y mac | gestionar emparejamiento, batería, permisos y calibración. procesar la ventana en el mac y presentar la transcripción local para revisión | ocultar la ventana protegida y conservar el texto sin enviarlo |
| estuche modular | alojar pantalla y accesorios intercambiables para infrarrojos en equipos propios, etiquetas nfc de inventario y sensores de banco | suspender la acción del accesorio sin interrumpir la función óptica |

## voz y permisos

el [ensayo acústico](planos/dictado.md) empieza con audio usb externo. al mantener pulsado el botón se captaría el murmullo. al soltarlo, el mac transcribiría el audio en local, descartaría la grabación y mostraría un borrador. cancelar debe impedir el envío. solo tras confirmar se compartiría texto con el agente. evaluar por separado si terceros detectan voz y si entienden palabras.

## integración mecánica

el [alojamiento](planos/r06/04-patilla.svg) reserva 54 × 10 × 5 mm. el módulo de referencia plano invade 3,2 mm del ancho. comparar una placa más estrecha con un cambio de sección. ensayar el [plegado](planos/r06/05-planta.svg) y la [articulación](planos/r06/07-bisagra.svg) en maqueta antes de fijar la salida del cable. repetir la medición de sincronía con y sin actividad de audio, radio y accesorios.

## sincronía de las gafas

ventana elegida → textura lineal → par metal → panel a 120 Hz → obturador global. en el diseño futuro, capturar una vez por par y retener la misma textura hasta terminarlo. para luminancia normalizada L, usar A = 0.5 + k(L − 0.5), 0 ≤ k ≤ 1, y B = 1 − A. codificar a srgb tras invertir. la media aritmética es 0.5. la cancelación perceptual requiere tiempos simétricos y respuesta adecuada del panel, ambos sin verificar.

- ruta b, preferida. enviar por ble tiempos reales de presentación y fase del par. estimar desfase entre relojes con muestras de demora mínima. el pll de las gafas predice aperturas. objetivo provisional de error residual p99 ≤ 0.5 ms.
- ruta a, alternativa. fotodiodo sobre parche de esquina para realimentar el pll. deja una referencia visible. decidir por jitter medido. separar nivel lógico de apertura de polaridad eléctrica. alternar polaridad entre períodos energizados para balance dc.
- límites previstos, sin verificar. una captura de software o cámara con exposición menor de 1/120 s puede revelar la imagen. riesgo de parpadeo periférico. el resto de la pantalla pierde aproximadamente la mitad de luz con apertura del 50 % y más con ventanas estrechas. no usar con secretos.

## banco de medición

solo patrón uniforme, sin captura ni gafas. la app solicita 120 Hz mediante CAMetalDisplayLink. el sistema puede variar la frecuencia. [presentedTime](https://developer.apple.com/documentation/metal/mtldrawable/presentedtime) mide presentación, no emisión óptica. registrar stderr durante al menos 61 s. cada informe cubre ≥60 s, con percentiles en ms, huecos estimados en períodos de 1/120 s e intervalos inválidos. descartar tomas con caídas, cadencia incorrecta o referencia contaminada.

dos opt101 → adc1 dma → usb → [análisis](../tools/README.md). referencia fija en columna izquierda, blanca en A. señal móvil arriba, centro y abajo. repetir según [montaje](../hardware/rig/wiring.md). usar escala nativa 1:1 y otra pantalla de control o ejecución diferida para evitar tapar el patrón. el barrido y la respuesta del lcd podrían dejar solo 25–35 % de filas limpias con respuesta de 3 ms. estimación sin verificar.

## contrato de datos

| tramo | datos | comprobación |
|---|---|---|
| pantalla → sondas | referencia fija en la primera columna y sonda móvil al 5, 50 y 95 % de altura | misma luminancia a = 0,8 y misma referencia en las tres tomas |
| sondas → esp32-s3 | adc1 alterna gpio1 y gpio2 a 20 000 conversiones/s nominales | 100 pares por bloque, señal 50 µs después de referencia |
| rig → usb | `S` inicia y `X` detiene. [serializador](../firmware/rig/src/packet.hpp) de 419 bytes por bloque | secuencia, crc8, temporización dma y continuidad |
| usb → [captura en swift](../mac/SWP/Model/RigUSB.swift) | puerto serie usb nativo a 115200, 8n1. 6 000 bloques por archivo de 2 514 000 bytes | sincronizar con el bloque cero válido, validar la toma y publicar el archivo sin reemplazar otro |
| [analizador](../tools/analyze_rig.py) → disco | tres binarios y nivel oscuro medido → tres mapas png y `summary.json` | rechazar archivos duplicados o corruptos y marcadores irregulares |
| disco → [análisis nativo](../mac/SWP/Model/NativeAnalysis.swift) | tres tomas de señal y una medición de oscuridad, hasta 8 mib por archivo | comprobar integridad, cadencia y marcador. evaluar la misma apertura en las tres posiciones |
| disco → [app swp](../mac/SWP/README.md) | lectura local del json, máximo 1 mib | verificar posiciones, umbrales, anchos y coherencia del resultado. sin envío de datos |

la app espera hasta 3 s sin recibir datos y limita la lectura total a 65 s. intenta enviar `X` al finalizar, cancelar o fallar la lectura. el firmware no confirma la parada. la [prueba serie](../mac/SWP/Tests/usb_checks.py) usa un pseudoterminal con datos sintéticos y compara el archivo byte a byte. no mide el rendimiento del enlace físico.

el [banco virtual](../mac/SWP/Model/VirtualRig.swift) crea un pseudoterminal por toma. espera `S`, genera los bloques y comprueba la recepción de `X` al completar la transferencia. a 10× cambia el ritmo de entrega y se mantienen los tiempos del adc. la carpeta temporal pertenece a la sesión virtual. el [ensayo de integración](../mac/SWP/Tests/VirtualRigChecks.swift) verifica el lector, los escenarios, el análisis y la marca sintética del json.

cada bloque usa little endian. bytes 0–3 para `SWP0`, 4–7 para la secuencia, 8–15 para el tiempo de fin de dma en µs, 16–17 para el número de pares y 18–417 para dos enteros de 16 bits por par. el byte 418 contiene el crc8 de los 418 anteriores. [prueba cruzada en c++ y python](../tools/test_packet.py).

al guardar un análisis nativo, el json incluye `phase_profiles` con 400 valores por posición. al abrirlo, la app reconstruye cada mapa de 400 inicios por 200 anchos. un informe sin perfiles conserva la lectura del resumen. el cursor de exploración es temporal y no cambia el dictamen guardado.

la app prioriza `best_common_window`, incluso si resulta demasiado corta. si falta, muestra `strongest_window_at_minimum_width_or_more`. el marcador p99 es un error óptico en µs. el p99 de pattern describe intervalos de presentación en ms. un informe coherente no acredita que la captura sea física. [prueba de integración con swift](../mac/SWP/Tests/check.py).

## decisión del gate 0

para una misma apertura (s,w) en las tres tomas, integrar luz corregida en esa ventana y otra desplazada medio ciclo. exigir (A−B)/(A+B) ≥ 0.6 con w ≥ 2.5 ms en ≥ 70 % de posiciones, es decir 3/3. con 0.8 frente a 0.2 el ideal es exactamente 0.6. cualquier mezcla reduce el margen a cero. repetir cerca del límite y revisar linealidad, oscuridad y recorte. tres puntos no acreditan cobertura continua ni seguridad. resultado pendiente.

si falla, detener antes de pcb. explorar panel más rápido o con iluminación estroboscópica, apertura segmentada por filas o menor zona útil. ensayar otro ancho o contraste solo como diagnóstico. repetir el gate original antes de avanzar.

## prueba mínima desde la raíz

leer [seguridad](safety.md). ejecutar en terminal con el patrón aislado. quitar --check solo para medir. teclas 1/2/3 para 0.2/0.5/0.8, esc para salir. riesgo pendiente de escalado del compositor y fluctuación térmica.

```sh
xcodebuild -project mac/Pattern/Pattern.xcodeproj -scheme Pattern -configuration Release CODE_SIGNING_ALLOWED=NO build
# en la ruta de productos release de xcode
Pattern.app/Contents/MacOS/Pattern --check
```
