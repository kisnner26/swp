# swp · una multiherramienta en forma de gafas

swp es un proyecto de gafas inteligentes inspirado en la filosofía modular de flipper zero. su función principal es poder programar en público con privacidad visual y dictar instrucciones a claude o codex en voz baja.

la idea es elegir una herramienta con la rueda de la patilla y confirmar con un toque. el [estuche modular](docs/architecture.md#alcance-del-sistema) ampliaría las gafas con accesorios intercambiables para controlar equipos por infrarrojos, leer etiquetas nfc de inventario y consultar sensores de banco.

[![boceto acotado de cristal 06 con frontal de 144 × 41 mm y patillas de 140 mm proyectados](docs/planos/cristal-06.svg)](docs/planos/cristal-06.svg)

**fase 0 · validación óptica pendiente.** el [plano frontal](docs/planos/r06/02-frontal.svg) define dos vanos de 52 × 31 mm separados por 22 mm. falta demostrar cuánto contraste recuperan las gafas y qué parte del murmullo entiende una persona cercana. no usar con información confidencial.

## mis gafas

capturas reales de la [app de macos](mac/SWP/README.md) en modo demo. haz clic en cada imagen para ampliarla. en la app, arrastra la montura para girarla y pulsa **patillas** para abrirla o plegarla.

| cristal 06 · sol | aire 01 · transparentes |
|---|---|
| [![cristal 06 de frente](docs/capturas/cristal-06.png)](docs/capturas/cristal-06.png) | [![aire 01 con patillas abiertas](docs/capturas/aire-01.png)](docs/capturas/aire-01.png) |
| **órbita 02 · redondas** | **horizonte 03 · aviador** |
| [![órbita 02 con cristales ámbar](docs/capturas/orbita-02.png)](docs/capturas/orbita-02.png) | [![horizonte 03 con doble puente](docs/capturas/horizonte-03.png)](docs/capturas/horizonte-03.png) |

### vista interna

abre **componentes** para ver ambas patillas en la montura elegida. mueve **separación** para sacar las placas de la carcasa o elige **placa** para inspeccionar una de ellas. la distribución es conceptual.

| vista general | patilla derecha |
|---|---|
| [![cristal 06 con ambas placas visibles](docs/capturas/interna-general.png)](docs/capturas/interna-general.png) | [![placa y batería en la patilla derecha](docs/capturas/interna-detalle.png)](docs/capturas/interna-detalle.png) |

### vinculación

en **mis gafas → vincular → simular**, elige un modelo, pulsa **simular detección** y luego **confirmar demo**. la guía de cinco pasos permite explorar la montura, los perfiles, el micrófono, la carga y los componentes.

| 1 · elegir modelo | 2 · confirmar detección | 3 · probar la montura |
|---|---|---|
| [![selector de modelo de prueba](docs/capturas/vincular-01.png)](docs/capturas/vincular-01.png) | [![confirmación de cristal 06](docs/capturas/vincular-02.png)](docs/capturas/vincular-02.png) | [![guía con las patillas abiertas](docs/capturas/vincular-03.png)](docs/capturas/vincular-03.png) |

la demo simula la conexión y la batería sin grabar audio. la vinculación física requiere implementar el [servicio bluetooth en las gafas](firmware/glasses/README.md) y validarlo con hardware.

## cómo se usaría

- **privacidad visual.** eliges una ventana en el mac. la pantalla alterna la imagen y su complemento a 120 hz. los obturadores se sincronizan para que puedas leerla. la protección prevista no cubre capturas de software ni cámaras rápidas.
- **dictado discreto.** mantienes pulsada la patilla y murmuras una instrucción. un micrófono de contacto detrás de la oreja recoge la señal. revisas la transcripción local antes de enviarla a claude o codex.
- **controles y app.** giras la rueda para elegir un perfil y pulsas para confirmar. la app reúne emparejamiento, batería, permisos y calibración.
- **estuche modular.** la pantalla y los accesorios intercambiables permiten ampliar el sistema con control infrarrojo de equipos propios, lectura de etiquetas nfc de inventario y sensores de banco.

## arquitectura del sistema

[**explorar la arquitectura completa**](docs/architecture.md) · [diagrama de interfaces](docs/planos/r06/08-sistema.svg) · [plan de validación](PLAN.md)

| recorrido | qué se decide |
|---|---|
| [del panel a los sensores](docs/architecture.md#banco-de-medición) | cómo comparar tres posiciones sin perder la fase del marcador |
| [del usb a la app de mac](docs/architecture.md#contrato-de-datos) | qué contiene cada bloque, cómo se detecta una captura dañada y cómo leer el informe |
| [del mac a los obturadores](docs/architecture.md#sincronía-de-las-gafas) | cómo comparar sincronización por bluetooth y referencia óptica |
| [de la patilla al agente](docs/architecture.md#voz-y-permisos) | cuándo se graba, dónde se transcribe y quién confirma el envío |
| [de la montura al estuche](docs/architecture.md#integración-mecánica) | qué cabe en la patilla y qué debe validarse con una maqueta |

## planos de construcción · cristal 06

**medidas nominales para maqueta.** abre cada lámina para ver las cotas completas. los perfiles de intercambio están en el paquete svg.

[![frontal de 144 × 41 mm con cotas y ejes de bisagra](docs/planos/r06/02-frontal.svg)](docs/planos/r06/02-frontal.svg)

| plegado y choque de patillas | asiento del obturador |
|---|---|
| [![planta con los dos cierres propuestos](docs/planos/r06/05-planta.svg)](docs/planos/r06/05-planta.svg) | [![corte con juntas y retén](docs/planos/r06/06-optica.svg)](docs/planos/r06/06-optica.svg) |
| **bisagra y juego del eje** | **apoyo del micrófono** |
| [![sección de la probeta de articulación](docs/planos/r06/07-bisagra.svg)](docs/planos/r06/07-bisagra.svg) | [![comparación de apoyos de 10, 12 y 14 mm](docs/planos/r06/09-contacto.svg)](docs/planos/r06/09-contacto.svg) |

[11 láminas en pdf](docs/planos/r06/cristal-06.pdf) · [15 svg, curvas e inventario](docs/planos/r06/cristal-06.zip) · [plantilla a4 al 100 %](docs/planos/r06/plantilla-a4.pdf) · [guía cad](docs/planos/r06/README.md)

abre [el visor](docs/planos/index.html) en local y selecciona **taller**. la sección a–a muestra el espacio disponible para electrónica.

[![captura real del visor con el corte de la patilla](docs/planos/visor.png)](docs/planos/r06/04-patilla.svg)

## probar la app de mac

capturas reales de swp en macos durante un ensayo con datos sintéticos. el mapa muestra el contraste de la posición central al variar el inicio y el ancho de la apertura.

[![mapa interactivo de contraste con los valores de las tres posiciones](docs/capturas/mapa.png)](docs/capturas/mapa.png)

| simulación usb · tercera toma en curso | informe · contraste por posición |
|---|---|
| [![transferencia de bloques del banco virtual](docs/capturas/simulacion.png)](docs/capturas/simulacion.png) | [![resultado del ensayo con tres posiciones sobre el umbral](docs/capturas/informe.png)](docs/capturas/informe.png) |

abre [swp en xcode](mac/SWP/SWP.xcodeproj) con swift 6 y ejecuta el esquema `SWP` en macos 14 o posterior. **ver ejemplo** abre tres mapas sintéticos sin destellos. cambia el inicio y el ancho de la apertura para comparar las tres posiciones. **planos** abre el dossier de construcción incluido.

**sin esp32-s3** abre **usb → simulación → simular las cuatro tomas**. al terminar, pulsa **analizar ensayo**. el [banco virtual](mac/SWP/README.md#simulación-usb) reproduce 60 s por toma en unos 6 s a velocidad 10×. permite probar fallos de conexión sin hardware ni destellos.

**usb** (⌘u) permite [capturar directamente desde el esp32-s3](mac/SWP/README.md#captura-usb) con progreso, cancelación y guardado local. el protocolo está probado con un puerto virtual. falta validarlo en el banco físico.

para [analizar un ensayo](mac/SWP/README.md), elige **nuevo ensayo** y selecciona la carpeta con las capturas del banco. el cálculo se ejecuta en el mac sin python. **guardar** conserva los mapas en un json que puedes volver a abrir. la app aún no controla gafas ni captura ventanas o audio.

## banco de pruebas

[pattern](mac/Pattern) genera el estímulo de prueba en macos. lee las [precauciones por destellos](docs/safety.md) antes de abrirlo. el [analizador](tools/README.md) evalúa tres capturas del [banco óptico](hardware/rig/wiring.md). el [firmware del esp32-s3](firmware/rig) se compila con platformio. faltan las mediciones físicas.

para probar el análisis y el formato de datos sin pantalla ni sensores, usa python 3.11 o superior, un entorno virtual y un compilador c++17.

```sh
python -m pip install -r tools/requirements.txt
python tools/analyze_rig.py --selftest
python tools/test_packet.py
# en mac con xcode
python mac/SWP/Tests/check.py
```
