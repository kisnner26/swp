# SWP | plan de validación
solo fase 0 autorizada. cada fase posterior requiere «continue» explícito además de cumplir la salida previa. fases 1–5 propuestas.

| fase | responsable | salida exigida |
|---|---|---|
|0 · viabilidad|orquestador (mac, integración, docs) + sol (rig, cableado, análisis)|pio run, xcodebuild, selftest. tres capturas válidas a 120 hz, mismo nivel 0.8, ventana global común w ≥ 2.5 ms con contraste ≥ 0.6 en ≥ 70 % de posiciones. sin datos queda pendiente. sin pase detener y evaluar alternativas de arquitectura.|
|1 · captura|orquestador|validar tcc, picker, contentRect, escala y oclusión entre procesos. comprobar en movimiento que cada par comparte textura y media lineal 0.5 para varios k.|
|2 · sincronía|orquestador + sol (esp32-c3)|comparar ble y óptica con reloj común, medir error residual p99 ≤ 0.5 ms durante 60 s y pérdida segura de enganche. revisar si falla.|
|3 · gafas|sol (firmware) + orquestador (hardware)|validar estado óptico, balance dc y transmisión con osciloscopio y fotodiodo. revisar alimentación y seguridad antes de uso humano.|
|4 · integración|orquestador|repetir gate óptico con gafas, contenido móvil y jitter real. validar cambio de pantalla, suspensión y pérdida de enlace sin exponer contenido por accidente.|
|5 · distribución|orquestador|probar instalación developer id notarizada con hardened runtime, permisos y desinstalación en mac limpio. bloquear venta hasta verificar seguridad, radio y transporte.|

## validación del alcance ampliado

el gate 0 mide únicamente viabilidad óptica. cada función adicional necesita evidencia propia. estas pruebas son propuestas para fases posteriores.

| área | prueba antes de integrarla |
|---|---|
| mecánica | comprobar la escala de la plantilla, el cierre de ambas patillas, los salientes del selector y el volumen del módulo con piezas inertes. registrar interferencias. |
| dictado | comparar murmullo y susurro con frases de programación en español. registrar errores de transcripción, palabras entendidas por terceros y detección de voz por separado. |
| app propia | ensayar emparejamiento, calibración, selección de perfiles y revocación de permisos. verificar que cancelar el borrador no envía texto al agente. |
| estuche | probar cada accesorio en equipos propios. medir consumo, temperatura y variación del error de sincronía al activar o retirar el módulo. |
| integración | desconectar por separado app, gafas y estuche. verificar el comportamiento previsto en la [arquitectura](docs/architecture.md) antes de usar contenido sensible. |

## contratos de fase 0
- mac/Pattern (orquestador). pantalla principal, marcador x=0 de un píxel físico a toda altura, blanco en A, negro en inversa. referencia fija arriba. 1/2/3 = 0.2/0.5/0.8. escape sale. xcodebuild -project mac/Pattern/Pattern.xcodeproj -scheme Pattern -configuration Release CODE_SIGNING_ALLOWED=NO build.
- firmware/rig y hardware/rig/wiring.md (sol rig). esp32-s3 devkitc-1 usb nativo serial/jtag, adc1 gpio1 referencia y gpio2 señal, dos opt101, 20 000 conversiones/s alternas dma, 10 000 pares/s. documentar protección, calibración y procedimiento. cd firmware/rig && pio run.
- flujo little endian sin padding, magic ASCII SWP0, uint32 secuencia de bloque (+1 módulo 2^32), uint64 esp_timer_get_time en us al completar bloque dma, uint16 número de pares siempre 100, luego 100 × (uint16 referencia, uint16 señal) códigos adc 12 bits, crc8 sobre todo lo anterior (poly 0x07 init 0 sin reflexión xor final 0). 419 bytes. desfase señal +50 us. detener ante overflow.
- tools/ (sol análisis). python tools/analyze_rig.py --selftest. python tools/analyze_rig.py --port /dev/cu.usbmodemXXX --seconds 60 --save top.bin (repetir center, bottom). python tools/analyze_rig.py --top top.bin --center center.bin --bottom bottom.bin --dark D --out results [--threshold 0.6 --min-width-ms 2.5 --fraction 0.7]. D = código negro medido con sonda de señal tapada. validar integridad, cadencia y marcador. alinear flancos ascendentes, integrar señal corregida por oscuridad en ventanas separadas medio período, C=(A−B)/(A+B), barrer inicio circular y ancho hasta medio período. tres mapas y resumen de mejor ventana común. documentar supuestos y pruebas en tools/.
- control usb. tras abrir el puerto enviar S (ascii) para iniciar y X para terminar. descartar datos previos a S.
