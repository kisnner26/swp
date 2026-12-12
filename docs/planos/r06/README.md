# swp · cristal 06

revisión de la montura ahumada con selector lateral. cada cota es nominal, propuesta para una maqueta pasiva. no hay dimensiones medidas sobre componentes, tolerancias generales ni autorización de fabricación. las láminas 01 a 10 están en a3. la 11 está en a4. el pdf conserva ambos tamaños.

## importación a cad

1. importar perfil-frontal.svg y perfil-patilla.svg por separado en mm. cada unidad de usuario es 1 mm. los archivos de perfil contienen solo curvas cerradas absolutas sin transformaciones. ignorar el trazo de 0,08. medir entre líneas centrales. el lienzo añade 1 mm por lado. calibrar por el ancho de geometría de 144 o 140, nunca por el lienzo.
2. usar el origen de la caja frontal superior izquierda visto desde fuera. x crece a la derecha del observador, y hacia abajo, z hacia el usuario. los nombres izq y der corresponden al plano. v01 está a la izquierda del observador. las dos exportaciones de vano conservan el origen frontal. no importar un vano dos veces. colocar el origen por coordenadas si el importador lo recentra.
3. en la patilla u apunta de la bisagra a la oreja, v hacia abajo. en el estado abierto nominal z = 10 + u − 3, y = 8 + v − 7. para un eje vertical cad ascendente invertir el signo de y. el perfil común de ambas patillas excluye mandos y cavidades. los ejes de la lámina 02 son proyecciones de referencia.
4. si se pierde continuidad, reconstruir con curvas.csv. m inicia, l une, q es bézier cuadrática con un control, z cierra al inicio. para una cúbica equivalente entre a y b con control q, usar a + 2(q − a)/3 y b + 2(q − b)/3. verificar tres lazos en el frontal y uno en la patilla. crear los dos vaciados del frontal expresamente.
5. comprobar la escala de la plantilla impresa al 100 % en ambos ejes con barra y cuadrado. presentar en cartulina. el patrón de vanos es solo una referencia visual. no cortar vidrio ni celdas.

## revisión antes de fabricar

- corregir el choque de patillas en plegado y verificar el volumen de la rueda, la reserva para la bisagra y los radios reales del flex. el escalonamiento de la lámina 05 es una alternativa sin validar.
- obtener del proveedor geometría útil, zona sellada, curvatura, conector, tolerancias y carga admisible de los obturadores. levantar el apoyo nasal, la apertura de patillas y la caída detrás de la oreja en una maqueta. el apoyo nam carece de soporte dimensionado.
- validar espesor de paredes, método de unión, masa, temperatura, consumo y antena. el [esp32-c3-mini-1](https://documentation.espressif.com/esp32-c3-mini-1_datasheet_en.pdf) plano no cabe en los 10 mm libres. ningún diagrama es un esquema de alimentación. el gate óptico sigue pendiente.

## reproducción

en el repositorio, ejecutar `python3 tools/cristal.py` con python 3.11+, rsvg-convert y pdfunite. desde el zip descomprimido, ejecutar el mismo comando en su raíz. las salidas se escriben en docs/planos/r06/. revisar el pdf y comprobar la barra. conservar el svg original tras cualquier conversión.
