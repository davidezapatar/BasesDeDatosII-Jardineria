/* =====================================================================
   SCRIPT 07 - VALIDAR LA CARGA Y ANALIZAR LOS DATOS DEL DATA MART
   Evidencia de aprendizaje 3 - Proceso ETL Jardineria (paso 4: Verificacion y analisis)
   Autor: David Esteban Zapata Rodriguez

   Parte A: pruebas para comprobar que la carga quedo bien.
   Parte B: consultas de analisis para la toma de decisiones.
   Al lado de cada consulta esta el resultado esperado.
   ===================================================================== */

USE Jardineria_DM;
GO

/* =============================== PARTE A: VALIDACION =============================== */

-- A1. Registros: Staging contra Data Mart (Esperado: diferencia 0 en todas)
SELECT 'DIM_TIEMPO' AS tabla, (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_TIEMPO) AS staging, (SELECT COUNT(*) FROM DIM_TIEMPO) AS data_mart
UNION ALL SELECT 'DIM_CATEGORIA', (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_CATEGORIA), (SELECT COUNT(*) FROM DIM_CATEGORIA)
UNION ALL SELECT 'DIM_PRODUCTO', (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_PRODUCTO), (SELECT COUNT(*) FROM DIM_PRODUCTO)
UNION ALL SELECT 'DIM_CLIENTE', (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_CLIENTE), (SELECT COUNT(*) FROM DIM_CLIENTE)
UNION ALL SELECT 'DIM_EMPLEADO', (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_EMPLEADO), (SELECT COUNT(*) FROM DIM_EMPLEADO)
UNION ALL SELECT 'DIM_ESTADO_PEDIDO', (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_ESTADO_PEDIDO), (SELECT COUNT(*) FROM DIM_ESTADO_PEDIDO)
UNION ALL SELECT 'FACT_VENTAS', (SELECT COUNT(*) FROM Jardineria_Staging.dbo.TRF_VENTAS), (SELECT COUNT(*) FROM FACT_VENTAS);
GO

-- A2. Totales: origen, Staging y Data Mart
-- Esperado: origen 8540 und. y 217738 (incluye la linea repetida);
--           Staging y Data Mart 8530 und. y 217038
SELECT 'origen jardineria' AS fuente, SUM(cantidad) AS unidades, SUM(cantidad * precio_unidad) AS dinero
FROM jardineria.dbo.detalle_pedido
UNION ALL
SELECT 'staging (TRF_VENTAS)', SUM(cantidad), SUM(total_venta) FROM Jardineria_Staging.dbo.TRF_VENTAS
UNION ALL
SELECT 'data mart (FACT_VENTAS)', SUM(cantidad), SUM(total_venta) FROM FACT_VENTAS;
GO

-- A3. Llaves foraneas sin pareja (Esperado: 0 en todas)
SELECT 'ventas sin fecha' AS prueba, COUNT(*) AS cantidad FROM FACT_VENTAS f LEFT JOIN DIM_TIEMPO d ON d.id_tiempo = f.id_tiempo WHERE d.id_tiempo IS NULL
UNION ALL SELECT 'ventas sin producto', COUNT(*) FROM FACT_VENTAS f LEFT JOIN DIM_PRODUCTO d ON d.id_producto = f.id_producto WHERE d.id_producto IS NULL
UNION ALL SELECT 'ventas sin categoria', COUNT(*) FROM FACT_VENTAS f LEFT JOIN DIM_CATEGORIA d ON d.id_categoria = f.id_categoria WHERE d.id_categoria IS NULL
UNION ALL SELECT 'ventas sin cliente', COUNT(*) FROM FACT_VENTAS f LEFT JOIN DIM_CLIENTE d ON d.id_cliente = f.id_cliente WHERE d.id_cliente IS NULL
UNION ALL SELECT 'ventas sin empleado', COUNT(*) FROM FACT_VENTAS f LEFT JOIN DIM_EMPLEADO d ON d.id_empleado = f.id_empleado WHERE d.id_empleado IS NULL
UNION ALL SELECT 'ventas sin estado', COUNT(*) FROM FACT_VENTAS f LEFT JOIN DIM_ESTADO_PEDIDO d ON d.id_estado = f.id_estado WHERE d.id_estado IS NULL;
GO

-- A4. Lineas repetidas en la tabla de hechos (Esperado: 0)
SELECT COUNT(*) AS lineas_repetidas
FROM (SELECT numero_pedido, id_producto FROM FACT_VENTAS GROUP BY numero_pedido, id_producto HAVING COUNT(*) > 1) AS r;
GO

-- A5. Coherencia de las medidas (Esperado: 0 en todas)
SELECT 'total distinto de cantidad x precio' AS prueba, COUNT(*) AS cantidad FROM FACT_VENTAS WHERE total_venta <> cantidad * precio_unidad
UNION ALL SELECT 'ganancia distinta de total - costo', COUNT(*) FROM FACT_VENTAS WHERE ganancia <> total_venta - costo_total
UNION ALL SELECT 'categoria de la venta distinta a la del producto', COUNT(*)
  FROM FACT_VENTAS f JOIN DIM_PRODUCTO p ON p.id_producto = f.id_producto JOIN DIM_CATEGORIA c ON c.id_categoria = f.id_categoria
  WHERE p.nombre_categoria <> c.nombre_categoria;
GO

-- A6. Historial de cargas (Esperado: si se ejecuta dos veces el script 06,
--     la carga 2 tiene los mismos numeros que la 1: no se duplico nada)
SELECT numero_carga, tabla, filas_staging, filas_data_mart, diferencia FROM ETL_CONTROL ORDER BY id_control;
GO

/* =============================== PARTE B: ANALISIS =============================== */

-- B1. Producto mas vendido (Esperado: AR-009 Thymus Vulgaris, 961 unidades)
SELECT TOP (5) p.codigo_producto, p.nombre_producto, p.nombre_categoria,
       SUM(f.cantidad) AS unidades, SUM(f.total_venta) AS dinero
FROM FACT_VENTAS f JOIN DIM_PRODUCTO p ON p.id_producto = f.id_producto
GROUP BY p.codigo_producto, p.nombre_producto, p.nombre_categoria
ORDER BY unidades DESC;
GO

-- B2. Categoria con mas productos (Esperado: Ornamentales, 154 productos)
SELECT c.nombre_categoria, c.total_productos,
       COUNT(DISTINCT f.id_producto) AS productos_vendidos,
       ISNULL(SUM(f.cantidad), 0) AS unidades,
       ISNULL(SUM(f.total_venta), 0) AS dinero
FROM DIM_CATEGORIA c LEFT JOIN FACT_VENTAS f ON f.id_categoria = c.id_categoria
GROUP BY c.nombre_categoria, c.total_productos
ORDER BY c.total_productos DESC;
GO

-- B3. Ventas por anio (Esperado: 2008 el de mas dinero, 118558; 2009 el de mas pedidos, 64)
SELECT t.anio, COUNT(DISTINCT f.numero_pedido) AS pedidos, SUM(f.cantidad) AS unidades, SUM(f.total_venta) AS dinero
FROM FACT_VENTAS f JOIN DIM_TIEMPO t ON t.id_tiempo = f.id_tiempo
GROUP BY t.anio
ORDER BY t.anio;
GO

-- B4. Ventas efectivas (sin pedidos rechazados) por anio
SELECT t.anio, SUM(f.total_venta) AS dinero_efectivo
FROM FACT_VENTAS f
JOIN DIM_TIEMPO t ON t.id_tiempo = f.id_tiempo
JOIN DIM_ESTADO_PEDIDO e ON e.id_estado = f.id_estado
WHERE e.es_venta_efectiva = 1
GROUP BY t.anio
ORDER BY t.anio;
GO

-- B5. Ventas por pais y zona comercial del cliente
SELECT c.zona_comercial, c.pais, COUNT(DISTINCT c.id_cliente) AS clientes_que_compraron,
       COUNT(DISTINCT f.numero_pedido) AS pedidos, SUM(f.total_venta) AS dinero
FROM FACT_VENTAS f JOIN DIM_CLIENTE c ON c.id_cliente = f.id_cliente
GROUP BY c.zona_comercial, c.pais
ORDER BY dinero DESC;
GO

-- B6. Los 5 mejores clientes
SELECT TOP (5) c.nombre_cliente, c.ciudad, c.pais, c.segmento_credito,
       COUNT(DISTINCT f.numero_pedido) AS pedidos, SUM(f.total_venta) AS dinero
FROM FACT_VENTAS f JOIN DIM_CLIENTE c ON c.id_cliente = f.id_cliente
GROUP BY c.nombre_cliente, c.ciudad, c.pais, c.segmento_credito
ORDER BY dinero DESC;
GO

-- B7. Ventas por representante de ventas y oficina
SELECT e.nombre_completo, e.oficina, e.ciudad_oficina,
       COUNT(DISTINCT f.id_cliente) AS clientes, SUM(f.total_venta) AS dinero
FROM FACT_VENTAS f JOIN DIM_EMPLEADO e ON e.id_empleado = f.id_empleado
GROUP BY e.nombre_completo, e.oficina, e.ciudad_oficina
ORDER BY dinero DESC;
GO

-- B8. Temporada: ventas por mes (todos los anios juntos)
SELECT t.mes, t.nombre_mes, COUNT(DISTINCT f.numero_pedido) AS pedidos, SUM(f.cantidad) AS unidades, SUM(f.total_venta) AS dinero
FROM FACT_VENTAS f JOIN DIM_TIEMPO t ON t.id_tiempo = f.id_tiempo
GROUP BY t.mes, t.nombre_mes
ORDER BY t.mes;
GO

-- B9. Ganancia por categoria y efecto de los precios atipicos
-- Esperado: ganancia real total 22; sin las lineas atipicas seria 44400
SELECT c.nombre_categoria,
       SUM(f.total_venta) AS dinero,
       SUM(f.ganancia) AS ganancia_real,
       SUM(CASE WHEN f.precio_atipico = 0 THEN f.ganancia ELSE 0 END) AS ganancia_sin_atipicos,
       SUM(f.descuento_total) AS descuentos
FROM FACT_VENTAS f JOIN DIM_CATEGORIA c ON c.id_categoria = f.id_categoria
GROUP BY c.nombre_categoria
ORDER BY dinero DESC;
GO

-- B10. Lineas con precio atipico (Esperado: 7 lineas; las 2 de Trachycarpus Fortunei hacen perder 44042)
SELECT f.numero_pedido, p.nombre_producto, f.cantidad, f.precio_unidad, p.precio_venta AS precio_catalogo,
       f.ganancia
FROM FACT_VENTAS f JOIN DIM_PRODUCTO p ON p.id_producto = f.id_producto
WHERE f.precio_atipico = 1
ORDER BY f.ganancia;
GO

-- B11. Cumplimiento de entregas, contando cada pedido una sola vez
-- (solo pedidos entregados con fechas coherentes). Esperado: 36 a tiempo y 29 con retraso
SELECT CASE x.entregado_a_tiempo WHEN 1 THEN 'A tiempo' ELSE 'Con retraso' END AS entrega,
       COUNT(*) AS pedidos,
       AVG(CAST(x.dias_entrega AS DECIMAL(10,2))) AS promedio_dias
FROM (SELECT DISTINCT numero_pedido, dias_entrega, entregado_a_tiempo
      FROM FACT_VENTAS
      WHERE entregado_a_tiempo IS NOT NULL) AS x
GROUP BY x.entregado_a_tiempo;
GO

-- B12. Pedidos por estado
SELECT e.estado, COUNT(DISTINCT f.numero_pedido) AS pedidos, SUM(f.total_venta) AS dinero
FROM FACT_VENTAS f JOIN DIM_ESTADO_PEDIDO e ON e.id_estado = f.id_estado
GROUP BY e.estado
ORDER BY dinero DESC;
GO
