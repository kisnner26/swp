# análisis óptico · fase 0

requiere python 3.11 o superior. desde la raíz del repo:

```sh
python -m pip install -r tools/requirements.txt
python tools/analyze_rig.py --selftest
python tools/test_packet.py
```

la segunda prueba usa un compilador c++17 local para comprobar dos bloques del serializador del firmware con el lector de python. simula las muestras del adc. queda pendiente compilar para el esp32-s3 y probar el enlace usb real.

mantén la sonda de referencia fija sobre el marcador y usa el nivel 0.8 en las tres capturas. mide el código oscuro de la sonda de señal según [el cableado](../hardware/rig/wiring.md). cambia de posición con el rig detenido.

```sh
python tools/analyze_rig.py --port /dev/cu.usbmodemXXX --seconds 60 --save top.bin
python tools/analyze_rig.py --port /dev/cu.usbmodemXXX --seconds 60 --save center.bin
python tools/analyze_rig.py --port /dev/cu.usbmodemXXX --seconds 60 --save bottom.bin
python tools/analyze_rig.py --top top.bin --center center.bin --bottom bottom.bin --dark D --out results
```

la captura envía `S` al abrir y `X` al terminar. sincroniza la lectura con el primer bloque válido de secuencia cero y guarda el archivo al completar una adquisición íntegra. el análisis exige tres capturas de contenido distinto (sha-256) y valida magic, cantidad de pares, crc8, códigos adc, continuidad modular de secuencia y cadencia dma. rechaza intervalos o residuos dma mayores a 2 ms respecto de su referencia y tasas medias adc fuera de ±2 %. exige al menos 30 ciclos completos del marcador, una amplitud de 64 códigos y 120 hz ±2 %, con cada semiperíodo dentro de ±10 % del previsto. estos márgenes son criterios del analizador.

se reconstruye el tiempo de muestreo a partir de la tasa media dma y se desplaza la señal +50 µs. se interpola cada ciclo a partir del flanco ascendente de referencia sobre una rejilla de 1/24 ms y se promedia por posición. se integra por trapecios la señal corregida por oscuridad para cada inicio circular y ancho hasta 8.333 ms. las ventanas a y b están separadas 8.333 ms. se usa el contraste firmado `(a-b)/(a+b)`. una media bajo el código oscuro o una suma nula invalida la celda.

`summary.json` incluye cadencia, error p99 de semiperíodo del marcador, proporción de códigos de señal en los rieles, la ventana común más ancha sobre el umbral y la de mayor contraste limitante entre las ventanas de ancho suficiente. los tres png muestran la misma escala y marcan la ventana elegida. los valores por defecto son contraste ≥0.6, ancho ≥2.5 ms y cobertura ≥70 %. con tres posiciones se requieren las tres. el estado del comando es 0 para pase, 1 para fallo óptico y 2 para adquisición o argumentos inválidos. se pueden variar los límites con `--threshold`, `--min-width-ms` y `--fraction` para explorar datos.

el selftest cubre crc, secuencia con vuelta modular, bloques corruptos o incompletos, cadencia y marcador inválidos, sincronización serial simulada, integración circular y casos de pase y fallo. quedan por verificar el puerto físico, el nivel 0.8, la calibración y la repetibilidad óptica. el promedio por fase expresa contraste agregado, y la medición representa solo las tres posiciones elegidas.
