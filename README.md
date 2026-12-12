# swp · selective window privacy

gafas de obturación activa para trabajar en público. el objetivo es que puedas leer una ventana seleccionada en tu mac y dictar instrucciones a claude o codex con un murmullo.

![captura del visor interactivo de la montura con acabado de espejo](docs/planos/visor.png)

[planos en pdf](docs/planos/swp.pdf) · [arquitectura](docs/architecture.md) · [ensayo de dictado](docs/planos/dictado.md)

## taller · revisión 04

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
