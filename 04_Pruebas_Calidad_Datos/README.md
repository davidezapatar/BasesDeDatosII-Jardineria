# Pruebas de calidad de datos

Este es el aporte nuevo de la Evidencia 4. El script `09_Pruebas_Calidad_Datos.sql` revisa la calidad de los datos en las tres bases de datos del proyecto. Cada resultado queda guardado en la tabla `CALIDAD_RESULTADOS` del data mart. Los resultados también están en `resultados_pruebas_calidad.csv`, que se abre con Excel.

## Qué se revisa

Las pruebas se agrupan en seis dimensiones de calidad.

| Dimensión | Pregunta que responde | Ejemplo |
|---|---|---|
| Completitud | ¿Falta algún dato? | Clientes sin región |
| Unicidad | ¿Hay algo repetido? | Una línea de pedido guardada dos veces |
| Validez | ¿Los valores tienen sentido y buen formato? | Letras dañadas o precios absurdos |
| Consistencia | ¿Los mismos datos coinciden entre tablas y bases? | "Spain" en una tabla y "España" en otra |
| Integridad | ¿Cada llave foránea apunta a algo que existe? | Una venta de un producto que no existe |
| Exactitud | ¿Los cálculos están bien hechos? | Total distinto de cantidad por precio |

Cada prueba cuenta los registros con problema y da un resultado:

- PASA: no hay ningún registro con problema.
- FALLA: hay registros con un error.
- ADVERTENCIA: hay registros raros que se marcaron para revisar. No se corrigen porque solo la empresa sabe cuál es el dato correcto.

## Cómo se usan

Las pruebas del origen buscan los problemas, así que se espera que varias fallen. Las del Staging y el data mart comprueban que el ETL los corrigió, así que se espera que pasen. Comparar las dos partes muestra el efecto del proceso ETL.

| Base de datos | Pruebas | Pasa | Advertencia | Falla |
|---|---|---|---|---|
| jardineria (origen) | 15 | 3 | 4 | 8 |
| Jardineria_Staging | 9 | 9 | 0 | 0 |
| Jardineria_DM (data mart) | 12 | 10 | 2 | 0 |

## Resultados en el origen

| Código | Dimensión | Tabla | Prueba | Revisados | Con problema | Resultado |
|---|---|---|---|---|---|---|
| O01 | Completitud | producto | Productos sin dimensiones | 276 | 62 | FALLA |
| O02 | Completitud | cliente | Clientes sin region | 36 | 5 | FALLA |
| O03 | Completitud | empleado | Segundo apellido vacio en lugar de NULL | 31 | 16 | FALLA |
| O04 | Completitud | pedido | Pedidos que no tienen productos | 115 | 13 | ADVERTENCIA |
| O05 | Unicidad | detalle_pedido | Lineas de pedido repetidas (mismo pedido y producto) | 318 | 1 | FALLA |
| O06 | Validez | producto | Nombres de producto con espacios sobrantes | 276 | 47 | FALLA |
| O07 | Validez | producto y cliente | Textos con letras danadas por mala codificacion | 312 | 3 | FALLA |
| O08 | Validez | detalle_pedido | Ventas con precio mas de 50 % lejos del catalogo | 318 | 7 | ADVERTENCIA |
| O09 | Validez | producto | Productos con precio de proveedor en 0 | 276 | 10 | ADVERTENCIA |
| O10 | Validez | detalle_pedido | Cantidades o precios en cero o negativos | 318 | 0 | PASA |
| O11 | Consistencia | cliente y oficina | Paises escritos distinto (USA, Spain, EEUU, Inglaterra...) | 45 | 37 | FALLA |
| O12 | Consistencia | pedido | Pedidos con fechas que no tienen sentido | 115 | 7 | ADVERTENCIA |
| O13 | Consistencia | Categoria_producto | Descripcion de categoria mal escrita | 5 | 1 | FALLA |
| O14 | Integridad | detalle_pedido | Lineas de pedido sin pedido o sin producto | 318 | 0 | PASA |
| O15 | Integridad | cliente | Clientes con representante de ventas que no existe | 36 | 0 | PASA |

Los 8 errores del origen se corrigieron en los scripts 02 y 04 de la carpeta `03_Proceso_ETL`. Las 4 advertencias son datos que no se pueden arreglar sin preguntarle a la empresa. Por eso se marcaron o se dejaron por fuera del cálculo.

## Resultados en el Staging

| Código | Dimensión | Tabla | Prueba | Revisados | Con problema | Resultado |
|---|---|---|---|---|---|---|
| S01 | Completitud | TRF_PRODUCTO | Productos sin dimensiones | 276 | 0 | PASA |
| S02 | Completitud | TRF_CLIENTE | Clientes sin region | 36 | 0 | PASA |
| S03 | Unicidad | STG_DETALLE_PEDIDO | Lineas de pedido repetidas | 317 | 0 | PASA |
| S04 | Validez | TRF_PRODUCTO | Nombres con espacios sobrantes | 276 | 0 | PASA |
| S05 | Validez | TRF_PRODUCTO y TRF_CLIENTE | Textos con letras danadas | 312 | 0 | PASA |
| S06 | Consistencia | TRF_CLIENTE y TRF_EMPLEADO | Paises que no estan escritos en espanol | 67 | 0 | PASA |
| S07 | Consistencia | STG_MAPA_UBICACION | Ciudades del origen que no estan en el mapa | 45 | 0 | PASA |
| S08 | Consistencia | TRF_VENTAS | Lineas que se perdieron entre STG_ y TRF_ | 317 | 0 | PASA |
| S09 | Integridad | TRF_VENTAS | Ventas con cliente o producto que no existe | 317 | 0 | PASA |

## Resultados en el data mart

| Código | Dimensión | Tabla | Prueba | Revisados | Con problema | Resultado |
|---|---|---|---|---|---|---|
| D01 | Integridad | FACT_VENTAS | Ventas con alguna llave foranea sin pareja | 317 | 0 | PASA |
| D02 | Unicidad | FACT_VENTAS | Lineas de venta repetidas | 317 | 0 | PASA |
| D03 | Unicidad | Dimensiones | Registros del origen cargados dos veces en una dimension | 343 | 0 | PASA |
| D04 | Completitud | Dimensiones | Textos vacios en columnas usadas para agrupar | 312 | 0 | PASA |
| D05 | Exactitud | FACT_VENTAS | Total distinto de cantidad por precio | 317 | 0 | PASA |
| D06 | Exactitud | FACT_VENTAS | Ganancia distinta de total menos costo | 317 | 0 | PASA |
| D07 | Consistencia | FACT_VENTAS | Diferencia de unidades contra el Staging | 8530 | 0 | PASA |
| D08 | Consistencia | FACT_VENTAS | Diferencia de dinero contra el origen sin la linea repetida | 317 | 0 | PASA |
| D09 | Consistencia | FACT_VENTAS | Categoria de la venta distinta a la del producto | 317 | 0 | PASA |
| D10 | Validez | FACT_VENTAS | Dias de entrega negativos | 210 | 0 | PASA |
| D11 | Validez | FACT_VENTAS | Ventas marcadas con precio atipico | 317 | 7 | ADVERTENCIA |
| D12 | Validez | DIM_PRODUCTO | Productos con margen del 100 % (sin costo registrado) | 276 | 10 | ADVERTENCIA |

Las dos advertencias del data mart son a propósito. Las 7 ventas con precio atípico quedan marcadas para que la empresa revise esos pedidos. Los 10 productos sin costo registrado necesitan que la empresa escriba su costo real.

## Cómo ejecutarlo

Primero se crea la base origen y se ejecutan los scripts 01 a 06 del proceso ETL (ver el README principal). Después se abre `09_Pruebas_Calidad_Datos.sql` en SQL Server Management Studio y se ejecuta. Al final muestra el resumen y el detalle de las 36 pruebas.
