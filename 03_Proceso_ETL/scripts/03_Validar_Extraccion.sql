/* =====================================================================
   SCRIPT 03 - VALIDAR QUE LOS DATOS QUEDARON BIEN EN EL STAGING
   Evidencia de aprendizaje 3 - Proceso ETL Jardineria (paso 1: Extraccion)
   Autor: David Esteban Zapata Rodriguez

   Cada consulta muestra una prueba. Al lado de cada una esta el
   resultado que se espera.
   ===================================================================== */

USE Jardineria_Staging;
GO

-- PRUEBA 1. Cantidad de registros: origen contra Staging
-- Esperado: todas las tablas con diferencia 0, menos detalle_pedido con 1 (la linea repetida)
SELECT 'oficina' AS tabla,
       (SELECT COUNT(*) FROM jardineria.dbo.oficina) AS en_origen,
       (SELECT COUNT(*) FROM STG_OFICINA) AS en_staging
UNION ALL SELECT 'empleado', (SELECT COUNT(*) FROM jardineria.dbo.empleado), (SELECT COUNT(*) FROM STG_EMPLEADO)
UNION ALL SELECT 'Categoria_producto', (SELECT COUNT(*) FROM jardineria.dbo.Categoria_producto), (SELECT COUNT(*) FROM STG_CATEGORIA)
UNION ALL SELECT 'cliente', (SELECT COUNT(*) FROM jardineria.dbo.cliente), (SELECT COUNT(*) FROM STG_CLIENTE)
UNION ALL SELECT 'producto', (SELECT COUNT(*) FROM jardineria.dbo.producto), (SELECT COUNT(*) FROM STG_PRODUCTO)
UNION ALL SELECT 'pedido', (SELECT COUNT(*) FROM jardineria.dbo.pedido), (SELECT COUNT(*) FROM STG_PEDIDO)
UNION ALL SELECT 'detalle_pedido', (SELECT COUNT(*) FROM jardineria.dbo.detalle_pedido), (SELECT COUNT(*) FROM STG_DETALLE_PEDIDO);
GO

-- PRUEBA 2. Totales de las ventas
-- Esperado: origen 8540 unidades y 217738 en dinero;
--           Staging 8530 unidades y 217038 (10 unidades y 700 menos = la linea repetida)
SELECT 'origen' AS fuente, SUM(cantidad) AS unidades, SUM(cantidad * precio_unidad) AS dinero
FROM jardineria.dbo.detalle_pedido
UNION ALL
SELECT 'staging', SUM(cantidad), SUM(cantidad * precio_unidad)
FROM STG_DETALLE_PEDIDO;
GO

-- PRUEBA 3. Registros "huerfanos" (que apuntan a algo que no existe)
-- Esperado: todas en 0
SELECT 'detalle sin pedido' AS prueba, COUNT(*) AS cantidad
FROM STG_DETALLE_PEDIDO d LEFT JOIN STG_PEDIDO p ON p.id_pedido = d.id_pedido WHERE p.id_pedido IS NULL
UNION ALL
SELECT 'detalle sin producto', COUNT(*)
FROM STG_DETALLE_PEDIDO d LEFT JOIN STG_PRODUCTO p ON p.id_producto = d.id_producto WHERE p.id_producto IS NULL
UNION ALL
SELECT 'producto sin categoria', COUNT(*)
FROM STG_PRODUCTO p LEFT JOIN STG_CATEGORIA c ON c.id_categoria = p.id_categoria WHERE c.id_categoria IS NULL
UNION ALL
SELECT 'pedido sin cliente', COUNT(*)
FROM STG_PEDIDO p LEFT JOIN STG_CLIENTE c ON c.id_cliente = p.id_cliente WHERE c.id_cliente IS NULL
UNION ALL
SELECT 'cliente sin representante', COUNT(*)
FROM STG_CLIENTE c LEFT JOIN STG_EMPLEADO e ON e.id_empleado = c.id_empleado_rep_ventas WHERE e.id_empleado IS NULL
UNION ALL
SELECT 'empleado sin oficina', COUNT(*)
FROM STG_EMPLEADO e LEFT JOIN STG_OFICINA o ON o.id_oficina = e.id_oficina WHERE o.id_oficina IS NULL
UNION ALL
SELECT 'empleado con jefe inexistente', COUNT(*)
FROM STG_EMPLEADO e LEFT JOIN STG_EMPLEADO j ON j.id_empleado = e.id_jefe WHERE e.id_jefe IS NOT NULL AND j.id_empleado IS NULL;
GO

-- PRUEBA 4. Limpieza de texto
-- Esperado: 0 textos con espacios sobrantes, 0 textos vacios y 0 letras dañadas
SELECT 'nombres de producto con espacios sobrantes' AS prueba, COUNT(*) AS cantidad
FROM STG_PRODUCTO WHERE nombre <> LTRIM(RTRIM(nombre)) OR DATALENGTH(nombre) <> DATALENGTH(LTRIM(RTRIM(nombre)))
UNION ALL
SELECT 'dimensiones vacias (deben ser NULL)', COUNT(*) FROM STG_PRODUCTO WHERE dimensiones = ''
UNION ALL
SELECT 'segundos apellidos vacios (deben ser NULL)', COUNT(*) FROM STG_EMPLEADO WHERE apellido2 = ''
UNION ALL
SELECT 'productos con letras dañadas', COUNT(*)
FROM STG_PRODUCTO WHERE nombre LIKE N'%' + NCHAR(195) + N'%' OR nombre LIKE N'%' + NCHAR(194) + N'%'
UNION ALL
SELECT 'clientes con letras dañadas', COUNT(*)
FROM STG_CLIENTE WHERE nombre_contacto LIKE N'%' + NCHAR(195) + N'%' OR nombre_cliente LIKE N'%' + NCHAR(195) + N'%';
GO

-- PRUEBA 5. Ejemplos de textos corregidos
-- Esperado: "Rosal bajo 1ª...", "Wisteria Sinensis INJERTADAS DECÓ" y "Fraçois"
-- (el origen escribe "Fraçois" sin la n; se arregla la letra dañada, no el nombre)
SELECT id_producto, codigo_producto, nombre FROM STG_PRODUCTO WHERE id_producto IN (32, 168);
SELECT id_cliente, nombre_cliente, nombre_contacto FROM STG_CLIENTE WHERE id_cliente = 31;
GO

-- PRUEBA 6. Paises unificados
-- Esperado clientes: Australia, España, Estados Unidos, Francia, Reino Unido
-- Esperado oficinas: Australia, España, Estados Unidos, Francia, Japón, Reino Unido
SELECT 'cliente' AS tabla, pais, COUNT(*) AS cantidad FROM STG_CLIENTE GROUP BY pais
UNION ALL
SELECT 'oficina', pais, COUNT(*) FROM STG_OFICINA GROUP BY pais
ORDER BY tabla, pais;
GO

-- PRUEBA 7. Pedidos con fechas inconsistentes
-- Esperado: 7 pedidos (24, 42, 43, 44, 64, 75 y 77)
SELECT id_pedido, fecha_pedido, fecha_esperada, fecha_entrega, estado
FROM STG_PEDIDO
WHERE fechas_inconsistentes = 1
ORDER BY id_pedido;
GO

-- PRUEBA 8. Categorias corregidas
SELECT id_categoria, nombre_categoria, descripcion FROM STG_CATEGORIA ORDER BY id_categoria;
GO

-- PRUEBA 9. Revisar el control de la carga
SELECT tabla_origen, registros_origen, registros_staging, diferencia, observacion, fecha_carga
FROM STG_CONTROL_CARGA ORDER BY id_control;
GO
