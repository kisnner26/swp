# rig óptico de fase 0

## cableado

usa un esp32-s3-devkitc-1 y dos opt101p. conecta la mac al puerto usb nativo del s3 con un cable de datos. toma 5 V del pin 5v0 de la placa y comparte gnd. monta y modifica el circuito con usb desconectado. [pinout y alimentación](https://docs.espressif.com/projects/esp-idf/en/v5.5/esp32s3/hw-reference/esp32s3/user-guide-devkitc-1.html)

| opt101p | conexión en ambas sondas |
|---|---|
| 1 | 5v0 y 100 nF cerámico a gnd junto al sensor |
| 3, 8 | gnd |
| 4, 5 | unir para usar la realimentación interna de 1 MΩ |
| 2, 6, 7 | dejar sin conexión |
| 5 | salida hacia el divisor propio de esa sonda |

verifica la orientación del encapsulado y cuenta pines desde la marca del pin 1. [opt101, pinout y circuito básico](https://www.ti.com/lit/ds/symlink/opt101.pdf)

```text
pin 5 ── 4.7 kΩ ──┬── gpio1 (referencia) o gpio2 (señal)
                  ├── 5.6 kΩ ── gnd
                  └── 10 nF ─── gnd
```

resistencias de 1 %. coloca el divisor y el condensador junto al adc. con 5.25 V en la salida, el nodo queda por debajo de 2.89 V incluso con las tolerancias indicadas. verifica polaridad, continuidad y ausencia de cortos con la placa apagada. con el gpio aún desconectado, mide 5v0 y los nodos en oscuridad y con luz intensa. conecta el gpio solo si ambos permanecen entre 0 y 2.9 V y el suministro entre 4.75 y 5.25 V. usa únicamente el 5v0 de la placa para evitar alimentar un gpio con el s3 apagado. el adc usa atenuación de 12 dB. [rangos del esp32-s3](https://www.espressif.com/sites/default/files/documentation/esp32-s3_datasheet_en.pdf)

## montaje y calibración

1. fija el brillo y desactiva brillo automático, true tone, night shift y hdr donde estén disponibles. selecciona promotion o 120 Hz en la pantalla principal. ejecuta el patrón y pulsa `3` para 0.8. conserva la frecuencia medida por el patrón. [ajustes de pantalla](https://support.apple.com/guide/mac-help/mh40768/mac) · [frecuencia](https://support.apple.com/en-us/102297)
2. oscurece la sala y cubre cada sonda con una capucha opaca mate. monta la señal perpendicular, con la abertura a 1–2 mm del vidrio y en x = 50 %. registra distancia y posiciones verticales cerca de 5 %, 50 % y 95 % del área activa. usa un separador blando sin apoyar el sensor ni presionar el panel.
3. fija la referencia arriba, sobre la primera columna física. usa una rendija opaca ajustada al ancho aparente de un píxel y comprueba su aislamiento con el patrón en `2`, donde el fondo queda constante. al mover la referencia un píxel fuera del marcador, el pulso debe caer al nivel de ruido. vuelve a centrarla, vuelve a `3` y mantenla fija durante las tres tomas. si la rendija no aísla el marcador, usa óptica de aumento y repite la prueba.
4. comprueba ambos canales con osciloscopio en el pin 5 y en el nodo adc. rechaza mesetas de recorte en el sensor, códigos pegados a los extremos en los niveles útiles, oscilaciones o flancos degradados. comprueba que la señal responde linealmente al voltaje en el rango medido y que tapar una sonda no cambia la otra. la atenuación y el divisor no calibran la no linealidad del adc.
5. con el patrón activo y la referencia destapada, tapa solo la sonda de señal con material opaco y toma `dark.bin`. calcula `D` como la mediana de sus códigos. compara una toma corta con pantalla negra y sonda montada para detectar luz ambiente y fugas. mantén brillo, abertura, distancia y ganancia durante todas las tomas.

## compilación y prueba

desde la raíz del proyecto, sustituye el puerto nativo que muestre `pio device list`.

```sh
(cd firmware/rig && pio run)
(cd firmware/rig && pio run -t upload --upload-port /dev/cu.usbmodemXXX)
python tools/analyze_rig.py --port /dev/cu.usbmodemXXX --seconds 2 --save dark.bin
D=$(python - <<'PY'
from pathlib import Path
from statistics import median
from struct import unpack_from

data = Path("dark.bin").read_bytes()
print(int(round(median(unpack_from("<H", data, block + 20 + 4 * pair)[0]
                       for block in range(0, len(data), 419)
                       for pair in range(100)))))
PY
)
python tools/analyze_rig.py --port /dev/cu.usbmodemXXX --seconds 60 --save top.bin
python tools/analyze_rig.py --port /dev/cu.usbmodemXXX --seconds 60 --save center.bin
python tools/analyze_rig.py --port /dev/cu.usbmodemXXX --seconds 60 --save bottom.bin
python tools/analyze_rig.py --top top.bin --center center.bin --bottom bottom.bin --dark "$D" --out results
```

destapa la señal antes de `top.bin`. mueve solo la sonda de señal entre las tres posiciones. el usb nativo espera `S` y transmite bloques de 419 bytes hasta `X`. la secuencia parte de 0 en cada toma. la marca temporal se lee en el callback de fin dma. hay 20 000 conversiones/s nominales y 10 000 pares/s, con señal 50 µs detrás de referencia. el crc-8 cubre encabezado y carga (polinomio 0x07, estado inicial y xor final cero, sin reflexión). ante desborde o error adc se detiene hasta reinicio. los errores salen por el puente usb-uart a 115200. [adc continuo](https://docs.espressif.com/projects/esp-idf/en/v5.5/esp32s3/api-reference/peripherals/adc_continuous.html) · [usb serial/jtag](https://docs.espressif.com/projects/esp-idf/en/v5.5/esp32s3/api-guides/usb-serial-jtag-console.html)

pendiente en hardware: verificar margen y linealidad adc, aislamiento óptico de la referencia, frecuencia y flancos reales, y las tres capturas del gate.
