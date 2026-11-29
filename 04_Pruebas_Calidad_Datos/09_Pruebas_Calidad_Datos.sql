/* =====================================================================
   SCRIPT 09 - PRUEBAS DE CALIDAD DE DATOS
   Evidencia de aprendizaje 4 - Proyecto integrador
   Autor: David Esteban Zapata Rodriguez
   Asignatura: Bases de Datos II (PREICA2602B020061)
   Motor: Microsoft SQL Server 2016 o superior

   Requisito: haber ejecutado CreacionJardineria.sql (carpeta 00_Base_Datos_Origen)
   y los scripts 01 a 06 de la carpeta 03_Proceso_ETL.
   Deben existir jardineria, Jardineria_Staging y Jardineria_DM.

   Que hace:
   Revisa la calidad de los datos en las tres bases de datos del proyecto
   y guarda cada resultado en la tabla CALIDAD_RESULTADOS del data mart.
     - En el ORIGEN las pruebas buscan los problemas (se espera que fallen).
     - En el STAGING y en el DATA MART comprueban que el ETL los corrigio
       (se espera que pasen).
   Dimensiones de calidad revisadas:
     COMPLETITUD  -> que no falten datos
     UNICIDAD     -> que nada este repetido
     VALIDEZ      -> que los valores tengan sentido y buen formato
     CONSISTENCIA -> que los mismos datos coincidan entre tablas y bases
     INTEGRIDAD   -> que cada llave foranea apunte a un registro que existe
     EXACTITUD    -> que los calculos esten bien hechos
   Resultado de cada prueba:
     PASA        -> 0 registros con problema
     FALLA       -> hay registros con un error
     ADVERTENCIA -> hay registros raros que se marcaron para revisar,
                    pero que no se pueden corregir sin preguntarle a la empresa
   ===================================================================== */

USE Jardineria_DM;
GO

DROP TABLE IF EXISTS CALIDAD_RESULTADOS;
GO
CREATE TABLE CALIDAD_RESULTADOS (
  codigo           VARCHAR(5)    NOT NULL,
  base_de_datos    VARCHAR(20)   NOT NULL,
  dimension        VARCHAR(15)   NOT NULL,
  tabla            VARCHAR(30)   NOT NULL,
  prueba           VARCHAR(120)  NOT NULL,
  tipo             VARCHAR(10)   NOT NULL,   -- 'error' o 'aviso'
  registros        INT           NOT NULL,   -- cuantos registros se revisaron
  con_problema     INT           NOT NULL,   -- cuantos tienen el problema
  resultado        VARCHAR(12)   NULL,
  accion           VARCHAR(150)  NOT NULL,   -- que se hizo con el problema
  fecha_prueba     DATETIME      NOT NULL CONSTRAINT DF_CALIDAD_fecha DEFAULT GETDATE(),
  CONSTRAINT PK_CALIDAD_RESULTADOS PRIMARY KEY (codigo)
);
GO

/* =====================================================================
   PARTE 1. BASE DE DATOS ORIGEN (jardineria)
   Diagnostico: aqui se encuentran los problemas.
   ===================================================================== */

INSERT INTO CALIDAD_RESULTADOS (codigo, base_de_datos, dimension, tabla, prueba, tipo, registros, con_problema, accion)
SELECT 'O01', 'jardineria', 'Completitud', 'producto', 'Productos sin dimensiones', 'error',
       (SELECT COUNT(*) FROM jardineria.dbo.producto),
       (SELECT COUNT(*) FROM jardineria.dbo.producto WHERE dimensiones IS NULL OR LTRIM(RTRIM(dimensiones)) = ''),
       'Corregido en el script 04: se escribe No informado'
UNION ALL
SELECT 'O02', 'jardineria', 'Completitud', 'cliente', 'Clientes sin region', 'error',
       (SELECT COUNT(*) FROM jardineria.dbo.cliente),
       (SELECT COUNT(*) FROM jardineria.dbo.cliente WHERE region IS NULL OR LTRIM(RTRIM(region)) = ''),
       'Corregido en el script 04 con el mapa de ubicaciones'
UNION ALL
SELECT 'O03', 'jardineria', 'Completitud', 'empleado', 'Segundo apellido vacio en lugar de NULL', 'error',
       (SELECT COUNT(*) FROM jardineria.dbo.empleado),
       (SELECT COUNT(*) FROM jardineria.dbo.empleado WHERE apellido2 IS NOT NULL AND LTRIM(RTRIM(apellido2)) = ''),
       'Corregido en el script 02: el texto vacio pasa a NULL'
UNION ALL
SELECT 'O04', 'jardineria', 'Completitud', 'pedido', 'Pedidos que no tienen productos', 'aviso',
       (SELECT COUNT(*) FROM jardineria.dbo.pedido),
       (SELECT COUNT(*) FROM jardineria.dbo.pedido p
         WHERE NOT EXISTS (SELECT 1 FROM jardineria.dbo.detalle_pedido d WHERE d.ID_pedido = p.ID_pedido)),
       'Se dejan en el Staging pero no generan ventas en el data mart'
UNION ALL
SELECT 'O05', 'jardineria', 'Unicidad', 'detalle_pedido', 'Lineas de pedido repetidas (mismo pedido y producto)', 'error',
       (SELECT COUNT(*) FROM jardineria.dbo.detalle_pedido),
       (SELECT COUNT(*) FROM (SELECT ID_pedido, ID_producto FROM jardineria.dbo.detalle_pedido
                              GROUP BY ID_pedido, ID_producto HAVING COUNT(*) > 1) AS r),
       'Corregido en el script 02 con SELECT DISTINCT'
UNION ALL
SELECT 'O06', 'jardineria', 'Validez', 'producto', 'Nombres de producto con espacios sobrantes', 'error',
       (SELECT COUNT(*) FROM jardineria.dbo.producto),
       (SELECT COUNT(*) FROM jardineria.dbo.producto WHERE DATALENGTH(nombre) <> DATALENGTH(LTRIM(RTRIM(nombre)))),
       'Corregido en el script 02 con fn_LimpiarTexto'
UNION ALL
SELECT 'O07', 'jardineria', 'Validez', 'producto y cliente', 'Textos con letras danadas por mala codificacion', 'error',
       (SELECT COUNT(*) FROM jardineria.dbo.producto) + (SELECT COUNT(*) FROM jardineria.dbo.cliente),
       (SELECT COUNT(*) FROM jardineria.dbo.producto
         WHERE nombre LIKE N'%' + NCHAR(195) + N'%' OR nombre LIKE N'%' + NCHAR(194) + N'%')
     + (SELECT COUNT(*) FROM jardineria.dbo.cliente
         WHERE nombre_contacto LIKE N'%' + NCHAR(195) + N'%' OR nombre_cliente LIKE N'%' + NCHAR(195) + N'%'),
       'Corregido en el script 02 con fn_LimpiarTexto'
UNION ALL
SELECT 'O08', 'jardineria', 'Validez', 'detalle_pedido', 'Ventas con precio mas de 50 % lejos del catalogo', 'aviso',
       (SELECT COUNT(*) FROM jardineria.dbo.detalle_pedido),
       (SELECT COUNT(*) FROM jardineria.dbo.detalle_pedido d
          JOIN jardineria.dbo.producto p ON p.ID_producto = d.ID_producto
         WHERE ABS(d.precio_unidad - p.precio_venta) > p.precio_venta * 0.5),
       'Marcadas con precio_atipico = 1 en el script 04 para que la empresa las revise'
UNION ALL
SELECT 'O09', 'jardineria', 'Validez', 'producto', 'Productos con precio de proveedor en 0', 'aviso',
       (SELECT COUNT(*) FROM jardineria.dbo.producto),
       (SELECT COUNT(*) FROM jardineria.dbo.producto WHERE precio_proveedor = 0),
       'No se puede inventar el costo. Se avisa en el analisis'
UNION ALL
SELECT 'O10', 'jardineria', 'Validez', 'detalle_pedido', 'Cantidades o precios en cero o negativos', 'error',
       (SELECT COUNT(*) FROM jardineria.dbo.detalle_pedido),
       (SELECT COUNT(*) FROM jardineria.dbo.detalle_pedido WHERE cantidad <= 0 OR precio_unidad <= 0),
       'Ninguna accion: no hay casos'
UNION ALL
SELECT 'O11', 'jardineria', 'Consistencia', 'cliente y oficina', 'Paises escritos distinto (USA, Spain, EEUU, Inglaterra...)', 'error',
       (SELECT COUNT(*) FROM jardineria.dbo.cliente) + (SELECT COUNT(*) FROM jardineria.dbo.oficina),
       (SELECT COUNT(*) FROM jardineria.dbo.cliente WHERE pais IN ('USA', 'Spain', 'France', 'United Kingdom'))
     + (SELECT COUNT(*) FROM jardineria.dbo.oficina WHERE pais IN ('EEUU', 'Inglaterra')),
       'Corregido en el script 02: todos los paises en espanol'
UNION ALL
SELECT 'O12', 'jardineria', 'Consistencia', 'pedido', 'Pedidos con fechas que no tienen sentido', 'aviso',
       (SELECT COUNT(*) FROM jardineria.dbo.pedido),
       (SELECT COUNT(*) FROM jardineria.dbo.pedido
         WHERE fecha_esperada < fecha_pedido
            OR (fecha_entrega IS NOT NULL AND fecha_entrega < fecha_pedido)
            OR (estado = 'Entregado' AND fecha_entrega IS NULL)),
       'Marcados con fechas_inconsistentes = 1. No se usan para medir entregas'
UNION ALL
SELECT 'O13', 'jardineria', 'Consistencia', 'Categoria_producto', 'Descripcion de categoria mal escrita', 'error',
       (SELECT COUNT(*) FROM jardineria.dbo.Categoria_producto),
       (SELECT COUNT(*) FROM jardineria.dbo.Categoria_producto WHERE CAST(descripcion_texto AS VARCHAR(255)) LIKE '2 para%'),
       'Corregido en el script 02'
UNION ALL
SELECT 'O14', 'jardineria', 'Integridad', 'detalle_pedido', 'Lineas de pedido sin pedido o sin producto', 'error',
       (SELECT COUNT(*) FROM jardineria.dbo.detalle_pedido),
       (SELECT COUNT(*) FROM jardineria.dbo.detalle_pedido d
         WHERE NOT EXISTS (SELECT 1 FROM jardineria.dbo.pedido p WHERE p.ID_pedido = d.ID_pedido)
            OR NOT EXISTS (SELECT 1 FROM jardineria.dbo.producto p WHERE p.ID_producto = d.ID_producto)),
       'Ninguna accion: no hay casos'
UNION ALL
SELECT 'O15', 'jardineria', 'Integridad', 'cliente', 'Clientes con representante de ventas que no existe', 'error',
       (SELECT COUNT(*) FROM jardineria.dbo.cliente),
       (SELECT COUNT(*) FROM jardineria.dbo.cliente c
         WHERE c.ID_empleado_rep_ventas IS NULL
            OR NOT EXISTS (SELECT 1 FROM jardineria.dbo.empleado e WHERE e.ID_empleado = c.ID_empleado_rep_ventas)),
       'Ninguna accion: no hay casos';
GO

/* =====================================================================
   PARTE 2. BASE DE DATOS STAGING (tablas TRF_ ya transformadas)
   Comprobacion: los problemas del origen ya no deben estar.
   ===================================================================== */

INSERT INTO CALIDAD_RESULTADOS (codigo, base_de_datos, dimension, tabla, prueba, tipo, registros, con_problema, accion)
SELECT 'S01', 'Staging', 'Completitud', 'TRF_PRODUCTO', 'Productos sin dimensiones', 'error',
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_PRODUCTO),
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_PRODUCTO WHERE dimensiones IS NULL OR LTRIM(RTRIM(dimensiones)) = ''),
       'Comprueba la correccion de O01'
UNION ALL
SELECT 'S02', 'Staging', 'Completitud', 'TRF_CLIENTE', 'Clientes sin region', 'error',
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_CLIENTE),
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_CLIENTE WHERE region IS NULL OR region = 'Sin region'),
       'Comprueba la correccion de O02'
UNION ALL
SELECT 'S03', 'Staging', 'Unicidad', 'STG_DETALLE_PEDIDO', 'Lineas de pedido repetidas', 'error',
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.STG_DETALLE_PEDIDO),
       (SELECT COUNT(*) FROM (SELECT id_pedido, id_producto FROM Jardineria_Staging.dbo.STG_DETALLE_PEDIDO
                              GROUP BY id_pedido, id_producto HAVING COUNT(*) > 1) AS r),
       'Comprueba la correccion de O05'
UNION ALL
SELECT 'S04', 'Staging', 'Validez', 'TRF_PRODUCTO', 'Nombres con espacios sobrantes', 'error',
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_PRODUCTO),
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_PRODUCTO
         WHERE DATALENGTH(nombre_producto) <> DATALENGTH(LTRIM(RTRIM(nombre_producto)))),
       'Comprueba la correccion de O06'
UNION ALL
SELECT 'S05', 'Staging', 'Validez', 'TRF_PRODUCTO y TRF_CLIENTE', 'Textos con letras danadas', 'error',
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_PRODUCTO) + (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_CLIENTE),
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_PRODUCTO
         WHERE nombre_producto LIKE N'%' + NCHAR(195) + N'%' OR nombre_producto LIKE N'%' + NCHAR(194) + N'%')
     + (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_CLIENTE
         WHERE nombre_contacto LIKE N'%' + NCHAR(195) + N'%' OR nombre_cliente LIKE N'%' + NCHAR(195) + N'%'),
       'Comprueba la correccion de O07'
UNION ALL
SELECT 'S06', 'Staging', 'Consistencia', 'TRF_CLIENTE y TRF_EMPLEADO', 'Paises que no estan escritos en espanol', 'error',
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_CLIENTE) + (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_EMPLEADO),
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_CLIENTE WHERE pais IN ('USA', 'Spain', 'France', 'United Kingdom', 'EEUU', 'Inglaterra'))
     + (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_EMPLEADO WHERE pais_oficina IN ('USA', 'Spain', 'France', 'United Kingdom', 'EEUU', 'Inglaterra')),
       'Comprueba la correccion de O11'
UNION ALL
SELECT 'S07', 'Staging', 'Consistencia', 'STG_MAPA_UBICACION', 'Ciudades del origen que no estan en el mapa', 'error',
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.STG_CLIENTE) + (SELECT COUNT(*) FROM Jardineria_Staging.dbo.STG_OFICINA),
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.STG_CLIENTE c
         WHERE NOT EXISTS (SELECT 1 FROM Jardineria_Staging.dbo.STG_MAPA_UBICACION m WHERE m.ciudad_origen = c.ciudad))
     + (SELECT COUNT(*) FROM Jardineria_Staging.dbo.STG_OFICINA o
         WHERE NOT EXISTS (SELECT 1 FROM Jardineria_Staging.dbo.STG_MAPA_UBICACION m WHERE m.ciudad_origen = o.ciudad)),
       'Asegura que todas las regiones quedaron normalizadas'
UNION ALL
SELECT 'S08', 'Staging', 'Consistencia', 'TRF_VENTAS', 'Lineas que se perdieron entre STG_ y TRF_', 'error',
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.STG_DETALLE_PEDIDO),
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.STG_DETALLE_PEDIDO) - (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_VENTAS),
       'La transformacion no debe perder ni agregar ventas'
UNION ALL
SELECT 'S09', 'Staging', 'Integridad', 'TRF_VENTAS', 'Ventas con cliente o producto que no existe', 'error',
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_VENTAS),
       (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_VENTAS v
         WHERE NOT EXISTS (SELECT 1 FROM Jardineria_Staging.dbo.TRF_CLIENTE c WHERE c.id_cliente = v.id_cliente)
            OR NOT EXISTS (SELECT 1 FROM Jardineria_Staging.dbo.TRF_PRODUCTO p WHERE p.id_producto = v.id_producto)),
       'Las ventas deben poder unirse con sus dimensiones';
GO

/* =====================================================================
   PARTE 3. DATA MART FINAL (Jardineria_DM)
   Comprobacion final: los datos que se usan para analizar.
   ===================================================================== */

INSERT INTO CALIDAD_RESULTADOS (codigo, base_de_datos, dimension, tabla, prueba, tipo, registros, con_problema, accion)
SELECT 'D01', 'Data mart', 'Integridad', 'FACT_VENTAS', 'Ventas con alguna llave foranea sin pareja', 'error',
       (SELECT COUNT(*) FROM FACT_VENTAS),
       (SELECT COUNT(*) FROM FACT_VENTAS f
         WHERE NOT EXISTS (SELECT 1 FROM DIM_TIEMPO d WHERE d.id_tiempo = f.id_tiempo)
            OR NOT EXISTS (SELECT 1 FROM DIM_PRODUCTO d WHERE d.id_producto = f.id_producto)
            OR NOT EXISTS (SELECT 1 FROM DIM_CATEGORIA d WHERE d.id_categoria = f.id_categoria)
            OR NOT EXISTS (SELECT 1 FROM DIM_CLIENTE d WHERE d.id_cliente = f.id_cliente)
            OR NOT EXISTS (SELECT 1 FROM DIM_EMPLEADO d WHERE d.id_empleado = f.id_empleado)
            OR NOT EXISTS (SELECT 1 FROM DIM_ESTADO_PEDIDO d WHERE d.id_estado = f.id_estado)),
       'Lo garantizan las restricciones FOREIGN KEY del script 05'
UNION ALL
SELECT 'D02', 'Data mart', 'Unicidad', 'FACT_VENTAS', 'Lineas de venta repetidas', 'error',
       (SELECT COUNT(*) FROM FACT_VENTAS),
       (SELECT COUNT(*) FROM (SELECT numero_pedido, id_producto FROM FACT_VENTAS
                              GROUP BY numero_pedido, id_producto HAVING COUNT(*) > 1) AS r),
       'Lo garantiza la restriccion UNIQUE del script 05'
UNION ALL
SELECT 'D03', 'Data mart', 'Unicidad', 'Dimensiones', 'Registros del origen cargados dos veces en una dimension', 'error',
       (SELECT COUNT(*) FROM DIM_PRODUCTO) + (SELECT COUNT(*) FROM DIM_CLIENTE) + (SELECT COUNT(*) FROM DIM_EMPLEADO),
       ((SELECT COUNT(*) FROM DIM_PRODUCTO) - (SELECT COUNT(DISTINCT id_producto_origen) FROM DIM_PRODUCTO))
     + ((SELECT COUNT(*) FROM DIM_CLIENTE) - (SELECT COUNT(DISTINCT id_cliente_origen) FROM DIM_CLIENTE))
     + ((SELECT COUNT(*) FROM DIM_EMPLEADO) - (SELECT COUNT(DISTINCT id_empleado_origen) FROM DIM_EMPLEADO)),
       'La carga incremental del script 06 no duplica'
UNION ALL
SELECT 'D04', 'Data mart', 'Completitud', 'Dimensiones', 'Textos vacios en columnas usadas para agrupar', 'error',
       (SELECT COUNT(*) FROM DIM_CLIENTE) + (SELECT COUNT(*) FROM DIM_PRODUCTO),
       (SELECT COUNT(*) FROM DIM_CLIENTE WHERE LTRIM(RTRIM(region)) = '' OR LTRIM(RTRIM(pais)) = '' OR LTRIM(RTRIM(ciudad)) = '')
     + (SELECT COUNT(*) FROM DIM_PRODUCTO WHERE LTRIM(RTRIM(nombre_categoria)) = '' OR LTRIM(RTRIM(dimensiones)) = ''),
       'Los vacios se reemplazaron en la transformacion'
UNION ALL
SELECT 'D05', 'Data mart', 'Exactitud', 'FACT_VENTAS', 'Total distinto de cantidad por precio', 'error',
       (SELECT COUNT(*) FROM FACT_VENTAS),
       (SELECT COUNT(*) FROM FACT_VENTAS WHERE total_venta <> cantidad * precio_unidad),
       'Recalcula cada linea'
UNION ALL
SELECT 'D06', 'Data mart', 'Exactitud', 'FACT_VENTAS', 'Ganancia distinta de total menos costo', 'error',
       (SELECT COUNT(*) FROM FACT_VENTAS),
       (SELECT COUNT(*) FROM FACT_VENTAS WHERE ganancia <> total_venta - costo_total),
       'Recalcula cada linea'
UNION ALL
SELECT 'D07', 'Data mart', 'Consistencia', 'FACT_VENTAS', 'Diferencia de unidades contra el Staging', 'error',
       (SELECT SUM(cantidad) FROM Jardineria_Staging.dbo.TRF_VENTAS),
       ABS((SELECT SUM(cantidad) FROM Jardineria_Staging.dbo.TRF_VENTAS) - (SELECT SUM(cantidad) FROM FACT_VENTAS)),
       'Las unidades deben ser iguales en las dos bases'
UNION ALL
SELECT 'D08', 'Data mart', 'Consistencia', 'FACT_VENTAS', 'Diferencia de dinero contra el origen sin la linea repetida', 'error',
       (SELECT COUNT(*) FROM FACT_VENTAS),
       CAST(ABS((SELECT SUM(cantidad * precio_unidad) FROM (SELECT DISTINCT ID_pedido, ID_producto, numero_linea, cantidad, precio_unidad
                                                           FROM jardineria.dbo.detalle_pedido) AS o)
                - (SELECT SUM(total_venta) FROM FACT_VENTAS)) AS INT),
       'El dinero del data mart debe cuadrar con el origen'
UNION ALL
SELECT 'D09', 'Data mart', 'Consistencia', 'FACT_VENTAS', 'Categoria de la venta distinta a la del producto', 'error',
       (SELECT COUNT(*) FROM FACT_VENTAS),
       (SELECT COUNT(*) FROM FACT_VENTAS f
          JOIN DIM_PRODUCTO p ON p.id_producto = f.id_producto
          JOIN DIM_CATEGORIA c ON c.id_categoria = f.id_categoria
         WHERE p.nombre_categoria <> c.nombre_categoria),
       'Las dos formas de llegar a la categoria deben coincidir'
UNION ALL
SELECT 'D10', 'Data mart', 'Validez', 'FACT_VENTAS', 'Dias de entrega negativos', 'error',
       (SELECT COUNT(*) FROM FACT_VENTAS WHERE dias_entrega IS NOT NULL),
       (SELECT COUNT(*) FROM FACT_VENTAS WHERE dias_entrega < 0),
       'Las fechas incoherentes se dejaron por fuera en el script 04'
UNION ALL
SELECT 'D11', 'Data mart', 'Validez', 'FACT_VENTAS', 'Ventas marcadas con precio atipico', 'aviso',
       (SELECT COUNT(*) FROM FACT_VENTAS),
       (SELECT COUNT(*) FROM FACT_VENTAS WHERE precio_atipico = 1),
       'Quedan marcadas para que la empresa revise los pedidos 11, 31, 57, 58, 74, 76 y 100'
UNION ALL
SELECT 'D12', 'Data mart', 'Validez', 'DIM_PRODUCTO', 'Productos con margen del 100 % (sin costo registrado)', 'aviso',
       (SELECT COUNT(*) FROM DIM_PRODUCTO),
       (SELECT COUNT(*) FROM DIM_PRODUCTO WHERE precio_proveedor = 0),
       'Se avisa en el analisis. La empresa debe registrar el costo';
GO

/* =====================================================================
   PARTE 4. CALIFICAR Y MOSTRAR LOS RESULTADOS
   ===================================================================== */

UPDATE CALIDAD_RESULTADOS
SET resultado = CASE
                  WHEN con_problema = 0 THEN 'PASA'
                  WHEN tipo = 'aviso'   THEN 'ADVERTENCIA'
                  ELSE 'FALLA'
                END;
GO

-- Resumen por base de datos
-- Esperado:  jardineria -> 3 PASA, 4 ADVERTENCIA, 8 FALLA
--            Staging    -> 9 PASA
--            Data mart  -> 10 PASA, 2 ADVERTENCIA
SELECT base_de_datos,
       SUM(CASE WHEN resultado = 'PASA' THEN 1 ELSE 0 END)        AS pasa,
       SUM(CASE WHEN resultado = 'ADVERTENCIA' THEN 1 ELSE 0 END) AS advertencia,
       SUM(CASE WHEN resultado = 'FALLA' THEN 1 ELSE 0 END)       AS falla
FROM CALIDAD_RESULTADOS
GROUP BY base_de_datos
ORDER BY CASE base_de_datos WHEN 'jardineria' THEN 1 WHEN 'Staging' THEN 2 ELSE 3 END;
GO

-- Detalle de todas las pruebas
SELECT codigo, base_de_datos, dimension, tabla, prueba, registros, con_problema, resultado, accion
FROM CALIDAD_RESULTADOS
ORDER BY CASE base_de_datos WHEN 'jardineria' THEN 1 WHEN 'Staging' THEN 2 ELSE 3 END, codigo;
GO
