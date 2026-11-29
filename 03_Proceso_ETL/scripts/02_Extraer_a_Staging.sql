/* =====================================================================
   SCRIPT 02 - TRAER LOS REGISTROS DE JARDINERIA AL STAGING
   Evidencia de aprendizaje 3 - Proceso ETL Jardineria (paso 1: Extraccion)
   Autor: David Esteban Zapata Rodriguez

   Este script se puede ejecutar las veces que se quiera: primero vacia
   las tablas STG_ y luego las vuelve a llenar desde jardineria.
   ===================================================================== */

USE Jardineria_Staging;
GO

/* ---------------------------------------------------------------------
   PASO 1. VACIAR LAS TABLAS DEL STAGING
   --------------------------------------------------------------------- */
TRUNCATE TABLE STG_DETALLE_PEDIDO;
TRUNCATE TABLE STG_PEDIDO;
TRUNCATE TABLE STG_PRODUCTO;
TRUNCATE TABLE STG_CLIENTE;
TRUNCATE TABLE STG_CATEGORIA;
TRUNCATE TABLE STG_EMPLEADO;
TRUNCATE TABLE STG_OFICINA;
TRUNCATE TABLE STG_CONTROL_CARGA;
GO

/* ---------------------------------------------------------------------
   PASO 2. OFICINAS
   Se unifica el nombre de los paises (EEUU -> Estados Unidos,
   Inglaterra -> Reino Unido) para que coincidan con los de los clientes.
   --------------------------------------------------------------------- */
INSERT INTO STG_OFICINA (id_oficina, codigo_oficina, ciudad, pais, region)
SELECT
  o.ID_oficina,
  dbo.fn_LimpiarTexto(o.Descripcion),
  dbo.fn_LimpiarTexto(o.ciudad),
  CASE dbo.fn_LimpiarTexto(o.pais)
    WHEN N'EEUU'       THEN N'Estados Unidos'
    WHEN N'Inglaterra' THEN N'Reino Unido'
    ELSE dbo.fn_LimpiarTexto(o.pais)
  END,
  dbo.fn_LimpiarTexto(o.region)
FROM jardineria.dbo.oficina AS o;
GO

/* ---------------------------------------------------------------------
   PASO 3. EMPLEADOS (sin email, extension: no sirven para el analisis)
   --------------------------------------------------------------------- */
INSERT INTO STG_EMPLEADO (id_empleado, nombre, apellido1, apellido2, puesto, id_oficina, id_jefe)
SELECT
  e.ID_empleado,
  dbo.fn_LimpiarTexto(e.nombre),
  dbo.fn_LimpiarTexto(e.apellido1),
  dbo.fn_LimpiarTexto(e.apellido2),      -- '' pasa a NULL
  dbo.fn_LimpiarTexto(e.puesto),
  e.ID_oficina,
  e.ID_jefe
FROM jardineria.dbo.empleado AS e;
GO

/* ---------------------------------------------------------------------
   PASO 4. CATEGORIAS (sin descripcion_html ni imagen: estan vacias)
   --------------------------------------------------------------------- */
INSERT INTO STG_CATEGORIA (id_categoria, nombre_categoria, descripcion)
SELECT
  c.Id_Categoria,
  dbo.fn_LimpiarTexto(c.Desc_Categoria),
  dbo.fn_LimpiarTexto(CAST(c.descripcion_texto AS NVARCHAR(4000)))
FROM jardineria.dbo.Categoria_producto AS c;
GO

-- Correcciones puntuales, comparando con el script original publicado de Jardineria:
-- la descripcion de Herramientas quedo como "2 para todo tipo de accion"
-- y la categoria Aromaticas perdio su tilde.
UPDATE STG_CATEGORIA
SET descripcion = N'Herramientas para todo tipo de acci' + NCHAR(243) + N'n'
WHERE nombre_categoria = N'Herramientas' AND descripcion LIKE N'2 para%';

UPDATE STG_CATEGORIA
SET nombre_categoria = N'Arom' + NCHAR(225) + N'ticas'
WHERE nombre_categoria = N'Aromaticas';
GO

/* ---------------------------------------------------------------------
   PASO 5. CLIENTES (sin telefono, fax ni direcciones)
   Paises en espanol y con el mismo nombre que usan las oficinas.
   --------------------------------------------------------------------- */
INSERT INTO STG_CLIENTE (id_cliente, nombre_cliente, nombre_contacto, apellido_contacto, ciudad,
                         region, pais, codigo_postal, id_empleado_rep_ventas, limite_credito)
SELECT
  cl.ID_cliente,
  dbo.fn_LimpiarTexto(cl.nombre_cliente),
  dbo.fn_LimpiarTexto(cl.nombre_contacto),
  dbo.fn_LimpiarTexto(cl.apellido_contacto),
  dbo.fn_LimpiarTexto(cl.ciudad),
  dbo.fn_LimpiarTexto(cl.region),
  CASE dbo.fn_LimpiarTexto(cl.pais)
    WHEN N'USA'            THEN N'Estados Unidos'
    WHEN N'Spain'          THEN N'Espa' + NCHAR(241) + N'a'
    WHEN N'France'         THEN N'Francia'
    WHEN N'United Kingdom' THEN N'Reino Unido'
    ELSE dbo.fn_LimpiarTexto(cl.pais)
  END,
  dbo.fn_LimpiarTexto(cl.codigo_postal),
  cl.ID_empleado_rep_ventas,
  cl.limite_credito
FROM jardineria.dbo.cliente AS cl;
GO

/* ---------------------------------------------------------------------
   PASO 6. PRODUCTOS (sin descripcion larga ni cantidad_en_stock)
   Se quitan los espacios sobrantes del nombre y se arreglan letras dañadas.
   --------------------------------------------------------------------- */
INSERT INTO STG_PRODUCTO (id_producto, codigo_producto, nombre, id_categoria, proveedor,
                          dimensiones, precio_venta, precio_proveedor)
SELECT
  p.ID_producto,
  dbo.fn_LimpiarTexto(p.CodigoProducto),
  dbo.fn_LimpiarTexto(p.nombre),
  p.Categoria,
  dbo.fn_LimpiarTexto(p.proveedor),
  dbo.fn_LimpiarTexto(p.dimensiones),    -- '' pasa a NULL
  p.precio_venta,
  p.precio_proveedor
FROM jardineria.dbo.producto AS p;
GO

/* ---------------------------------------------------------------------
   PASO 7. PEDIDOS (sin comentarios)
   Se marca con fechas_inconsistentes = 1 el pedido cuyas fechas no
   tienen sentido. No se cambian las fechas porque no se sabe cual es
   la correcta; solo se dejan señaladas.
   --------------------------------------------------------------------- */
INSERT INTO STG_PEDIDO (id_pedido, fecha_pedido, fecha_esperada, fecha_entrega, estado,
                        id_cliente, fechas_inconsistentes)
SELECT
  pe.ID_pedido,
  pe.fecha_pedido,
  pe.fecha_esperada,
  pe.fecha_entrega,
  dbo.fn_LimpiarTexto(pe.estado),
  pe.ID_cliente,
  CASE
    WHEN pe.fecha_esperada < pe.fecha_pedido THEN 1
    WHEN pe.fecha_entrega IS NOT NULL AND pe.fecha_entrega < pe.fecha_pedido THEN 1
    WHEN pe.estado = 'Entregado' AND pe.fecha_entrega IS NULL THEN 1
    ELSE 0
  END
FROM jardineria.dbo.pedido AS pe;
GO

/* ---------------------------------------------------------------------
   PASO 8. DETALLE DE PEDIDOS
   DISTINCT elimina la linea repetida que trae el origen
   (pedido 101, producto 87, aparece dos veces exactamente igual).
   --------------------------------------------------------------------- */
INSERT INTO STG_DETALLE_PEDIDO (id_pedido, id_producto, numero_linea, cantidad, precio_unidad)
SELECT DISTINCT
  d.ID_pedido,
  d.ID_producto,
  d.numero_linea,
  d.cantidad,
  d.precio_unidad
FROM jardineria.dbo.detalle_pedido AS d;
GO

/* ---------------------------------------------------------------------
   PASO 9. REGISTRO DE CONTROL DE LA CARGA
   --------------------------------------------------------------------- */
INSERT INTO STG_CONTROL_CARGA (tabla_origen, tabla_staging, registros_origen, registros_staging, diferencia, observacion)
SELECT 'oficina', 'STG_OFICINA',
       (SELECT COUNT(*) FROM jardineria.dbo.oficina), (SELECT COUNT(*) FROM STG_OFICINA),
       (SELECT COUNT(*) FROM jardineria.dbo.oficina) - (SELECT COUNT(*) FROM STG_OFICINA),
       'Paises unificados'
UNION ALL
SELECT 'empleado', 'STG_EMPLEADO',
       (SELECT COUNT(*) FROM jardineria.dbo.empleado), (SELECT COUNT(*) FROM STG_EMPLEADO),
       (SELECT COUNT(*) FROM jardineria.dbo.empleado) - (SELECT COUNT(*) FROM STG_EMPLEADO),
       'Segundo apellido vacio pasa a NULL'
UNION ALL
SELECT 'Categoria_producto', 'STG_CATEGORIA',
       (SELECT COUNT(*) FROM jardineria.dbo.Categoria_producto), (SELECT COUNT(*) FROM STG_CATEGORIA),
       (SELECT COUNT(*) FROM jardineria.dbo.Categoria_producto) - (SELECT COUNT(*) FROM STG_CATEGORIA),
       'Descripcion de Herramientas y tilde de Aromaticas corregidas'
UNION ALL
SELECT 'cliente', 'STG_CLIENTE',
       (SELECT COUNT(*) FROM jardineria.dbo.cliente), (SELECT COUNT(*) FROM STG_CLIENTE),
       (SELECT COUNT(*) FROM jardineria.dbo.cliente) - (SELECT COUNT(*) FROM STG_CLIENTE),
       'Paises en espanol y letras corregidas'
UNION ALL
SELECT 'producto', 'STG_PRODUCTO',
       (SELECT COUNT(*) FROM jardineria.dbo.producto), (SELECT COUNT(*) FROM STG_PRODUCTO),
       (SELECT COUNT(*) FROM jardineria.dbo.producto) - (SELECT COUNT(*) FROM STG_PRODUCTO),
       'Espacios sobrantes y letras corregidas'
UNION ALL
SELECT 'pedido', 'STG_PEDIDO',
       (SELECT COUNT(*) FROM jardineria.dbo.pedido), (SELECT COUNT(*) FROM STG_PEDIDO),
       (SELECT COUNT(*) FROM jardineria.dbo.pedido) - (SELECT COUNT(*) FROM STG_PEDIDO),
       'Pedidos con fechas raras marcados'
UNION ALL
SELECT 'detalle_pedido', 'STG_DETALLE_PEDIDO',
       (SELECT COUNT(*) FROM jardineria.dbo.detalle_pedido), (SELECT COUNT(*) FROM STG_DETALLE_PEDIDO),
       (SELECT COUNT(*) FROM jardineria.dbo.detalle_pedido) - (SELECT COUNT(*) FROM STG_DETALLE_PEDIDO),
       'Se elimino 1 linea repetida (pedido 101, producto 87)';
GO

SELECT tabla_origen, tabla_staging, registros_origen, registros_staging, diferencia, observacion
FROM STG_CONTROL_CARGA
ORDER BY id_control;
GO
