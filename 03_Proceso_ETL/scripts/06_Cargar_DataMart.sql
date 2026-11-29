/* =====================================================================
   SCRIPT 06 - CARGAR EL DATA MART DESDE EL STAGING
   Evidencia de aprendizaje 3 - Proceso ETL Jardineria (paso 3: Carga)
   Autor: David Esteban Zapata Rodriguez

   Lee las tablas TRF_ del Staging (ya transformadas) y las carga en el
   data mart Jardineria_DM.

   Es una CARGA INCREMENTAL: se puede ejecutar muchas veces sin duplicar.
     - Dimensiones: si el registro ya existe, se ACTUALIZA; si es nuevo, se INSERTA.
     - Hechos: solo se insertan las lineas de pedido que todavia no existen,
       y a las que ya existen se les actualiza el estado y la entrega
       (por ejemplo, un pedido que paso de "Pendiente" a "Entregado").
   Orden: primero las dimensiones y despues los hechos, porque los hechos
   necesitan las llaves de las dimensiones (integridad referencial).
   ===================================================================== */

USE Jardineria_DM;
GO

/* ===================== 1. DIM_TIEMPO ===================== */
INSERT INTO DIM_TIEMPO (id_tiempo, fecha, anio, semestre, trimestre, mes, nombre_mes, anio_mes,
                        dia, dia_semana, nombre_dia, es_fin_de_semana)
SELECT s.id_tiempo, s.fecha, s.anio, s.semestre, s.trimestre, s.mes, s.nombre_mes, s.anio_mes,
       s.dia, s.dia_semana, s.nombre_dia, s.es_fin_de_semana
FROM Jardineria_Staging.dbo.TRF_TIEMPO AS s
WHERE NOT EXISTS (SELECT 1 FROM DIM_TIEMPO AS d WHERE d.id_tiempo = s.id_tiempo);
GO

/* ===================== 2. DIM_CATEGORIA ===================== */
UPDATE DIM_CATEGORIA
SET nombre_categoria = s.nombre_categoria,
    descripcion      = s.descripcion,
    total_productos  = s.total_productos
FROM Jardineria_Staging.dbo.TRF_CATEGORIA AS s
WHERE DIM_CATEGORIA.id_categoria_origen = s.id_categoria;
GO
INSERT INTO DIM_CATEGORIA (id_categoria_origen, nombre_categoria, descripcion, total_productos)
SELECT s.id_categoria, s.nombre_categoria, s.descripcion, s.total_productos
FROM Jardineria_Staging.dbo.TRF_CATEGORIA AS s
WHERE NOT EXISTS (SELECT 1 FROM DIM_CATEGORIA AS d WHERE d.id_categoria_origen = s.id_categoria);
GO

/* ===================== 3. DIM_PRODUCTO ===================== */
UPDATE DIM_PRODUCTO
SET codigo_producto   = s.codigo_producto,
    nombre_producto   = s.nombre_producto,
    nombre_categoria  = s.nombre_categoria,
    proveedor         = s.proveedor,
    dimensiones       = s.dimensiones,
    precio_venta      = s.precio_venta,
    precio_proveedor  = s.precio_proveedor,
    margen_unitario   = s.margen_unitario,
    porcentaje_margen = s.porcentaje_margen,
    rango_precio      = s.rango_precio
FROM Jardineria_Staging.dbo.TRF_PRODUCTO AS s
WHERE DIM_PRODUCTO.id_producto_origen = s.id_producto;
GO
INSERT INTO DIM_PRODUCTO (id_producto_origen, codigo_producto, nombre_producto, nombre_categoria, proveedor,
                          dimensiones, precio_venta, precio_proveedor, margen_unitario, porcentaje_margen,
                          rango_precio)
SELECT s.id_producto, s.codigo_producto, s.nombre_producto, s.nombre_categoria, s.proveedor,
       s.dimensiones, s.precio_venta, s.precio_proveedor, s.margen_unitario, s.porcentaje_margen,
       s.rango_precio
FROM Jardineria_Staging.dbo.TRF_PRODUCTO AS s
WHERE NOT EXISTS (SELECT 1 FROM DIM_PRODUCTO AS d WHERE d.id_producto_origen = s.id_producto);
GO

/* ===================== 4. DIM_CLIENTE ===================== */
UPDATE DIM_CLIENTE
SET nombre_cliente   = s.nombre_cliente,
    nombre_contacto  = s.nombre_contacto,
    ciudad           = s.ciudad,
    region           = s.region,
    pais             = s.pais,
    zona_comercial   = s.zona_comercial,
    limite_credito   = s.limite_credito,
    segmento_credito = s.segmento_credito
FROM Jardineria_Staging.dbo.TRF_CLIENTE AS s
WHERE DIM_CLIENTE.id_cliente_origen = s.id_cliente;
GO
INSERT INTO DIM_CLIENTE (id_cliente_origen, nombre_cliente, nombre_contacto, ciudad, region, pais,
                         zona_comercial, limite_credito, segmento_credito)
SELECT s.id_cliente, s.nombre_cliente, s.nombre_contacto, s.ciudad, s.region, s.pais,
       s.zona_comercial, s.limite_credito, s.segmento_credito
FROM Jardineria_Staging.dbo.TRF_CLIENTE AS s
WHERE NOT EXISTS (SELECT 1 FROM DIM_CLIENTE AS d WHERE d.id_cliente_origen = s.id_cliente);
GO

/* ===================== 5. DIM_EMPLEADO ===================== */
UPDATE DIM_EMPLEADO
SET nombre_completo = s.nombre_completo,
    puesto          = s.puesto,
    oficina         = s.codigo_oficina,
    ciudad_oficina  = s.ciudad_oficina,
    region_oficina  = s.region_oficina,
    pais_oficina    = s.pais_oficina,
    zona_comercial  = s.zona_comercial,
    nombre_jefe     = s.nombre_jefe
FROM Jardineria_Staging.dbo.TRF_EMPLEADO AS s
WHERE DIM_EMPLEADO.id_empleado_origen = s.id_empleado;
GO
INSERT INTO DIM_EMPLEADO (id_empleado_origen, nombre_completo, puesto, oficina, ciudad_oficina,
                          region_oficina, pais_oficina, zona_comercial, nombre_jefe)
SELECT s.id_empleado, s.nombre_completo, s.puesto, s.codigo_oficina, s.ciudad_oficina,
       s.region_oficina, s.pais_oficina, s.zona_comercial, s.nombre_jefe
FROM Jardineria_Staging.dbo.TRF_EMPLEADO AS s
WHERE NOT EXISTS (SELECT 1 FROM DIM_EMPLEADO AS d WHERE d.id_empleado_origen = s.id_empleado);
GO

/* ===================== 6. DIM_ESTADO_PEDIDO ===================== */
UPDATE DIM_ESTADO_PEDIDO
SET es_venta_efectiva = s.es_venta_efectiva
FROM Jardineria_Staging.dbo.TRF_ESTADO_PEDIDO AS s
WHERE DIM_ESTADO_PEDIDO.estado = s.estado;
GO
INSERT INTO DIM_ESTADO_PEDIDO (estado, es_venta_efectiva)
SELECT s.estado, s.es_venta_efectiva
FROM Jardineria_Staging.dbo.TRF_ESTADO_PEDIDO AS s
WHERE NOT EXISTS (SELECT 1 FROM DIM_ESTADO_PEDIDO AS d WHERE d.estado = s.estado);
GO

/* ===================== 7. FACT_VENTAS ===================== */
-- 7.1 Lineas que ya estaban: se actualiza lo que puede cambiar con el tiempo
UPDATE FACT_VENTAS
SET id_estado          = de.id_estado,
    dias_entrega       = v.dias_entrega,
    entregado_a_tiempo = v.entregado_a_tiempo
FROM Jardineria_Staging.dbo.TRF_VENTAS AS v
JOIN DIM_PRODUCTO      AS dp ON dp.id_producto_origen = v.id_producto
JOIN DIM_ESTADO_PEDIDO AS de ON de.estado             = v.estado
WHERE FACT_VENTAS.numero_pedido = v.id_pedido
  AND FACT_VENTAS.id_producto   = dp.id_producto;
GO

-- 7.2 Lineas nuevas: se buscan las llaves sustitutas de cada dimension
INSERT INTO FACT_VENTAS (id_tiempo, id_producto, id_categoria, id_cliente, id_empleado, id_estado,
                         numero_pedido, numero_linea, cantidad, precio_unidad, total_venta, costo_total,
                         ganancia, descuento_total, precio_atipico, dias_entrega, entregado_a_tiempo)
SELECT
  t.id_tiempo, dp.id_producto, dc.id_categoria, dcl.id_cliente, de.id_empleado, des.id_estado,
  v.id_pedido, v.numero_linea, v.cantidad, v.precio_unidad, v.total_venta, v.costo_total,
  v.ganancia, v.descuento_total, v.precio_atipico, v.dias_entrega, v.entregado_a_tiempo
FROM Jardineria_Staging.dbo.TRF_VENTAS AS v
JOIN DIM_TIEMPO        AS t   ON t.id_tiempo            = v.id_tiempo
JOIN DIM_PRODUCTO      AS dp  ON dp.id_producto_origen  = v.id_producto
JOIN DIM_CATEGORIA     AS dc  ON dc.id_categoria_origen = v.id_categoria
JOIN DIM_CLIENTE       AS dcl ON dcl.id_cliente_origen  = v.id_cliente
JOIN DIM_EMPLEADO      AS de  ON de.id_empleado_origen  = v.id_empleado
JOIN DIM_ESTADO_PEDIDO AS des ON des.estado             = v.estado
WHERE NOT EXISTS (SELECT 1 FROM FACT_VENTAS AS f
                  WHERE f.numero_pedido = v.id_pedido AND f.id_producto = dp.id_producto);
GO

/* ===================== 8. REGISTRO DE LA CARGA ===================== */
-- Primero se calcula el numero de esta carga y se guarda en una tabla temporal
SELECT ISNULL(MAX(numero_carga), 0) + 1 AS numero
INTO #numero_carga
FROM ETL_CONTROL;
GO
INSERT INTO ETL_CONTROL (numero_carga, tabla, filas_staging, filas_data_mart, diferencia)
SELECT n.numero, x.tabla, x.filas_staging, x.filas_data_mart, x.filas_staging - x.filas_data_mart
FROM #numero_carga AS n
CROSS JOIN (
  SELECT 'DIM_TIEMPO' AS tabla,
         (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_TIEMPO) AS filas_staging,
         (SELECT COUNT(*) FROM DIM_TIEMPO) AS filas_data_mart
  UNION ALL SELECT 'DIM_CATEGORIA', (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_CATEGORIA), (SELECT COUNT(*) FROM DIM_CATEGORIA)
  UNION ALL SELECT 'DIM_PRODUCTO', (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_PRODUCTO), (SELECT COUNT(*) FROM DIM_PRODUCTO)
  UNION ALL SELECT 'DIM_CLIENTE', (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_CLIENTE), (SELECT COUNT(*) FROM DIM_CLIENTE)
  UNION ALL SELECT 'DIM_EMPLEADO', (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_EMPLEADO), (SELECT COUNT(*) FROM DIM_EMPLEADO)
  UNION ALL SELECT 'DIM_ESTADO_PEDIDO', (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_ESTADO_PEDIDO), (SELECT COUNT(*) FROM DIM_ESTADO_PEDIDO)
  UNION ALL SELECT 'FACT_VENTAS', (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_VENTAS), (SELECT COUNT(*) FROM FACT_VENTAS)
) AS x;
GO
DROP TABLE #numero_carga;
GO

-- Resultado de la carga. Esperado: diferencia 0 en las 7 tablas
SELECT numero_carga, tabla, filas_staging, filas_data_mart, diferencia, fecha_carga
FROM ETL_CONTROL
WHERE numero_carga = (SELECT MAX(numero_carga) FROM ETL_CONTROL)
ORDER BY id_control;
GO
