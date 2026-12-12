# seguridad · fase 0

**riesgo de crisis fotosensibles**. el patrón alterna luz intensa a pantalla completa. a 120 cuadros/s hay 60 ciclos/s. esa frecuencia no garantiza seguridad. aislar visualmente el banco antes de iniciar, evitar exposición propia y de terceros y medir con sensores. detener con esc ante molestias. sin ensayos con personas. [epilepsy foundation](https://www.epilepsy.com/what-is-epilepsy/seizure-triggers/photosensitivity)

el rig se alimenta por usb. verificar los voltajes del [montaje](../hardware/rig/wiring.md) antes de conectar el adc. no necesita batería ni radio.

- gafas futuras con lipo 1s. protección, carga, temperatura y seguridad junto al rostro sin verificar. antes del envío comprobar documentación y resumen de ensayos un 38.3 para la batería exacta, embalaje, marcado y condiciones del transportista según ruta. [phmsa](https://www.phmsa.dot.gov/lithiumbatteries)
- radio futura. elegir módulo precertificado y revisar antena, integración, exposición, etiquetado y obligaciones del producto final en cada destino. fcc en ee. uu. y evaluación red para marcado ce en la ue. conformidad sin verificar. [fcc, 47 cfr 15.212](https://www.ecfr.gov/current/title-47/section-15.212) · [directiva 2014/53/ue](https://eur-lex.europa.eu/eli/dir/2014/53/oj/eng)

prueba mínima sin destellos tras compilar según [arquitectura](architecture.md) con `Pattern.app/Contents/MacOS/Pattern --check`. el resultado solo valida el pipeline gráfico. riesgos ópticos, eléctricos y regulatorios abiertos.
