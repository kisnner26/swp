# swp · arquitectura y gate 0

## alcance del sistema

swp busca que una persona pueda trabajar con su mac en un espacio compartido, controlar qué ventana se ve, dictar una instrucción sin hablar a volumen normal y manejar herramientas de escritorio desde las gafas. la [arquitectura funcional](planos/r06/08-sistema.svg) reparte el trabajo entre tres piezas. el recorrido siguiente describe el diseño propuesto.

| componente | responsabilidad | si se pierde el enlace |
|---|---|---|
| gafas | sincronizar los obturadores, seleccionar perfiles con la rueda y activar el micrófono de contacto al mantener pulsado el botón | indicar pérdida de sincronía y detener el dictado |
| app complementaria y mac | gestionar emparejamiento, batería, permisos y calibración. procesar la ventana en el mac y presentar la transcripción local para revisión | ocultar la ventana protegida y conservar el texto sin enviarlo |
| estuche modular | alojar pantalla y accesorios intercambiables para infrarrojos en equipos propios, etiquetas nfc de inventario y sensores de banco | suspender la acción del accesorio sin interrumpir la función óptica |

la prueba de [dictado](planos/dictado.md) empieza con audio usb externo. el envío a claude o codex requeriría confirmación. la transcripción local y el procesamiento posterior por el agente son etapas distintas. las mediciones de audibilidad son independientes del gate óptico.

la [revisión mecánica 06](planos/r06/README.md) deja abiertos el plegado, el anclaje y el espacio para electrónica. antes de integrar accesorios hay que comparar la sincronía óptica con y sin actividad de audio y radio. el [plan de validación](../PLAN.md) describe las pruebas pendientes.

## hipótesis óptica

ventana elegida → textura lineal → par metal → panel a 120 Hz → obturador global. en el diseño futuro, capturar una vez por par y retener la misma textura hasta terminarlo. para luminancia normalizada L, usar A = 0.5 + k(L − 0.5), 0 ≤ k ≤ 1, y B = 1 − A. codificar a srgb tras invertir. la media aritmética es 0.5. la cancelación perceptual requiere tiempos simétricos y respuesta adecuada del panel, ambos sin verificar.

- ruta b, preferida. enviar por ble tiempos reales de presentación y fase del par. estimar desfase entre relojes con muestras de demora mínima. el pll de las gafas predice aperturas. objetivo provisional de error residual p99 ≤ 0.5 ms.
- ruta a, alternativa. fotodiodo sobre parche de esquina para realimentar el pll. deja una referencia visible. decidir por jitter medido. separar nivel lógico de apertura de polaridad eléctrica. alternar polaridad entre períodos energizados para balance dc.
- límites previstos, sin verificar. una captura de software o cámara con exposición menor de 1/120 s puede revelar la imagen. riesgo de parpadeo periférico. el resto de la pantalla pierde aproximadamente la mitad de luz con apertura del 50 % y más con ventanas estrechas. no usar con secretos.

## ensayo previo a pcb

solo patrón uniforme, sin captura ni gafas. la app solicita 120 Hz mediante CAMetalDisplayLink. el sistema puede variar la frecuencia. [presentedTime](https://developer.apple.com/documentation/metal/mtldrawable/presentedtime) mide presentación, no emisión óptica. registrar stderr durante al menos 61 s. cada informe cubre ≥60 s, con percentiles en ms, huecos estimados en períodos de 1/120 s e intervalos inválidos. descartar tomas con caídas, cadencia incorrecta o referencia contaminada.

dos opt101 → adc1 dma → usb → [análisis](../tools/README.md). referencia fija en columna izquierda, blanca en A. señal móvil arriba, centro y abajo. repetir según [montaje](../hardware/rig/wiring.md). usar escala nativa 1:1 y otra pantalla de control o ejecución diferida para evitar tapar el patrón. el barrido y la respuesta del lcd podrían dejar solo 25–35 % de filas limpias con respuesta de 3 ms. estimación sin verificar.

**regla**. para una misma apertura (s,w) en las tres tomas, integrar luz corregida en esa ventana y otra desplazada medio ciclo. exigir (A−B)/(A+B) ≥ 0.6 con w ≥ 2.5 ms en ≥ 70 % de posiciones, es decir 3/3. con 0.8 frente a 0.2 el ideal es exactamente 0.6. cualquier mezcla reduce el margen a cero. repetir cerca del límite y revisar linealidad, oscuridad y recorte. tres puntos no acreditan cobertura continua ni seguridad. resultado pendiente.

si falla, detener antes de pcb. explorar panel más rápido o con iluminación estroboscópica, apertura segmentada por filas o menor zona útil. ensayar otro ancho o contraste solo como diagnóstico. repetir el gate original antes de avanzar.

## prueba mínima desde la raíz

leer [seguridad](safety.md). ejecutar en terminal con el patrón aislado. quitar --check solo para medir. teclas 1/2/3 para 0.2/0.5/0.8, esc para salir. riesgo pendiente de escalado del compositor y fluctuación térmica.

```sh
xcodebuild -project mac/Pattern/Pattern.xcodeproj -scheme Pattern -configuration Release CODE_SIGNING_ALLOWED=NO build
# en la ruta de productos release de xcode
Pattern.app/Contents/MacOS/Pattern --check
```
