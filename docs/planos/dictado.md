# dictado discreto · propuesta 02

objetivo de uso en biblioteca. articular un murmullo que el pc transcriba y que una persona cercana no entienda. distinguir dos resultados distintos, detectar que alguien habla y entender lo que dice. si se exige que nadie oiga nada, cualquier detección importa.

el [estudio de heracleous et al.](https://www.isca-archive.org/interspeech_2005/heracleous05_interspeech.pdf) describe un micrófono nam detrás de la oreja y adaptación del reconocimiento. falta comprobar español, términos de programación y ajuste de la patilla. el sensor recoge vibraciones en tejido. no cancela el sonido emitido al aire ni lee pensamientos.

## prototipo independiente del obturador

- comparar posición y estabilidad con apoyo flexible desmontable. probar al girar la cabeza, teclear y mover la mandíbula. evitar que el pulsador transmita golpes al sensor. como control, probar también una tecla del pc.
- probar primero con preamplificador e interfaz de audio usb externa. mantener el audio fuera del canal de sincronía óptica. falta escoger transductor, ganancia e interfaz. no se ha fabricado ni integrado.
- mantener pulsado para grabar, mostrar indicador, soltar para transcribir en el equipo y descartar el audio. presentar borrador editable. solo enviar el texto al agente tras confirmación. el destino puede procesar ese texto fuera del pc.
- para identificadores difíciles, seleccionar el fragmento en el editor y dictar la intención. nunca dictar claves. si se necesita silencio estricto, usar texto.

## ensayo mínimo propuesto

sin destellos y en sala controlada, usar frases ficticias y oyentes voluntarios sin ver la boca ni la pantalla. alternar al azar pausas de silencio, susurro y murmullo nam. usar frases diferentes para ajustar el reconocimiento y para evaluarlo. incluir nombres de archivo, comandos, negaciones y español mezclado con inglés. ejemplo de prueba, «no borres la rama fix-login».

registrar por separado palabras erróneas del transcriptor, identificadores exactos, negaciones omitidas, latencia y correcciones. a 0.5 y 1 m, anotar por oyente cuándo detectó voz, falsas alarmas durante pausas y palabras entendidas sin mostrar opciones. comparar con el ruido ambiente registrado durante las pausas. si alguien recupera palabras, la prueba de confidencialidad falla para esa condición. una ronda sin detecciones no prueba silencio universal.

sin compilación de audio en esta revisión. para revisar la propuesta, abrir index.html en la pestaña 04. quedan sin verificar acoplamiento, comodidad, fuga acústica y reconocimiento. el gate óptico permanece independiente.
