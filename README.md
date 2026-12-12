# swp · selective window privacy

gafas de obturación activa para trabajar en público. el objetivo es que puedas leer una ventana seleccionada en tu mac y dictar instrucciones a claude o codex con un murmullo.

![captura del visor interactivo de la montura con acabado de espejo](docs/planos/visor.png)

[planos en pdf](docs/planos/swp.pdf) · [arquitectura](docs/architecture.md) · [ensayo de dictado](docs/planos/dictado.md)

## planos mecánicos · revisión 06

[15 svg y datos de curvas](docs/planos/r06/cristal-06.zip) · [11 láminas en pdf](docs/planos/r06/cristal-06.pdf) · [plantilla a4](docs/planos/r06/plantilla-a4.pdf) · [guía cad](docs/planos/r06/README.md)

![frente y patilla de la montura ahumada](docs/planos/r06/conjunto.png)

el frontal nominal mide 144 × 41 mm. la lámina 05 muestra la interferencia de las patillas al plegarse. la 07 plantea una probeta para evaluar el giro antes de definir el anclaje. quedan pendientes la validación óptica y el ajuste físico.

## concepto 05 · gafas multifunción

![render conceptual de gafas con selector físico y estuche modular](docs/planos/multiherramienta.png)

la rueda de la patilla seleccionaría perfiles. una pulsación confirmaría la acción y mantener el botón activaría el dictado. el estuche alojaría la pantalla y accesorios para controlar equipos propios por infrarrojos, leer etiquetas nfc de inventario o conectar sensores de banco. la app gestionaría permisos y perfiles. son funciones propuestas, inspiradas en el [flipper zero](https://flipper.net/products/flipper-zero).

el [esp32-c3-mini-1 de referencia](https://documentation.espressif.com/esp32-c3-mini-1_datasheet_en.pdf) mide 13,2 × 16,6 × 2,4 mm. en posición plana supera en 3,2 mm el ancho disponible de 10 mm. comparar una placa más estrecha con una carcasa mayor antes de seleccionar componentes. quedan pendientes autonomía, disipación, radio y sincronía con las herramientas activas.

## taller · revisiones 04 y 05

[dossier de construcción](docs/planos/taller/construccion.pdf) · [plantilla a4 al 100 %](docs/planos/taller/ajuste.pdf)

imprime la plantilla sin ajustar a página. comprueba la barra de 100 mm con una regla antes de recortar. las cotas son propuestas para una maqueta pasiva. los renders ilustran la forma y el acabado. para las medidas de la maqueta usa las láminas m–01 a m–06.

para regenerar las láminas y ambos pdf, ejecuta `node tools/planos.mjs` desde la raíz con librsvg y poppler instalados.

## app complementaria

las gafas tendrán su propia app. la propuesta reúne emparejamiento, batería, calibración y controles de privacidad. para dictar, mantendrás pulsada la patilla y revisarás el texto antes de enviarlo al agente. la app está en diseño.

## estado del prototipo

fase 0. el visor muestra un render conceptual. quedan por medir el contraste recuperado en tres zonas de la pantalla y la audibilidad del murmullo. evita usar el prototipo con información confidencial.

- abre `docs/planos/index.html` en local para explorar la montura y los cuatro planos iniciales y la pestaña taller.
- [pattern](mac/Pattern) genera el patrón de ensayo en macos. lee las [precauciones por destellos](docs/safety.md) antes de ejecutarlo.
- el [analizador](tools/README.md) procesa las capturas ópticas. el repositorio incluye el serializador del [banco de pruebas](hardware/rig/wiring.md). el firmware completo sigue pendiente de compilación.

## pruebas sin hardware

con python 3.11 o superior y un compilador c++17, desde un entorno virtual activo, ejecuta

```sh
python -m pip install -r tools/requirements.txt
python tools/analyze_rig.py --selftest
python tools/test_packet.py
```
