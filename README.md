# swp · gafas multifunción para trabajar en público

swp combina gafas de obturación activa, una app propia y un estuche modular. el objetivo es poder programar en una biblioteca o un espacio compartido, leer una ventana del mac con privacidad y dictar instrucciones a un agente sin hablar a volumen normal.

![concepto de las gafas con rueda lateral, estuche con pantalla y módulo extraíble](docs/planos/multiherramienta.png)

**fase 0 · validación óptica pendiente.** la imagen muestra el concepto industrial. falta demostrar cuánto contraste recuperan las gafas y qué parte del murmullo entiende una persona cercana. no usar con información confidencial.

## cómo se usaría

- **privacidad visual.** eliges una ventana en el mac. la pantalla alterna la imagen y su complemento a 120 hz. los obturadores se sincronizan para que puedas leerla. la protección prevista no cubre capturas de software ni cámaras rápidas.
- **dictado discreto.** mantienes pulsada la patilla y murmuras una instrucción. un micrófono de contacto detrás de la oreja recoge la señal. revisas la transcripción local antes de enviarla a claude o codex.
- **controles y app.** giras la rueda para elegir un perfil y pulsas para confirmar. la app reúne emparejamiento, batería, permisos y calibración.
- **estuche modular.** la pantalla y los accesorios intercambiables permiten ampliar el sistema con control infrarrojo de equipos propios, lectura de etiquetas nfc de inventario y sensores de banco.

[arquitectura](docs/architecture.md) · [plan de validación](PLAN.md) · [ensayo de dictado](docs/planos/dictado.md)

## taller · cristal 06

abre [el visor](docs/planos/index.html) en local y selecciona **taller** para recorrer los planos, ampliar detalles y guardar cada svg. esta captura muestra el espacio disponible para electrónica en la patilla.

![captura del taller con la sección transversal de la patilla y sus cotas](docs/planos/visor.png)

[11 láminas en pdf](docs/planos/r06/cristal-06.pdf) · [15 svg, curvas e inventario](docs/planos/r06/cristal-06.zip) · [plantilla a4 a escala real](docs/planos/r06/plantilla-a4.pdf) · [guía para cad](docs/planos/r06/README.md)

las medidas son propuestas para una maqueta pasiva. quedan por resolver el [plegado de las patillas](docs/planos/r06/05-planta.svg) y el [espacio para el módulo de control](docs/planos/taller/07.svg).

## qué se puede probar hoy

[pattern](mac/Pattern) genera el estímulo de prueba en macos. lee las [precauciones por destellos](docs/safety.md) antes de abrirlo. el [analizador](tools/README.md) evalúa tres capturas del [banco óptico](hardware/rig/wiring.md). el repositorio incluye el serializador del rig. el firmware completo sigue pendiente de compilación.

para probar el análisis y el formato de datos sin pantalla ni sensores, usa python 3.11 o superior, un entorno virtual y un compilador c++17.

```sh
python -m pip install -r tools/requirements.txt
python tools/analyze_rig.py --selftest
python tools/test_packet.py
```
