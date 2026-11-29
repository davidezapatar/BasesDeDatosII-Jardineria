/* =====================================================================
   SCRIPT 04 - TRANSFORMACION DE LOS DATOS EN EL STAGING
   Evidencia de aprendizaje 3 - Proceso ETL Jardineria (paso 2: Transformacion)
   Autor: David Esteban Zapata Rodriguez
   Asignatura: Bases de Datos II (PREICA2602B020061)
   Motor: Microsoft SQL Server 2016 o superior

   Requisito: haber ejecutado los scripts 01, 02 y 03.

   Este script NO toca las tablas STG_ (que son la copia del origen).
   Crea tablas nuevas con prefijo TRF_ que ya tienen los datos listos para
   el data mart, aplicando tres tecnicas:
     - LIMPIEZA:       quitar datos vacios, repetidos o mal escritos
     - NORMALIZACION:  escribir lo mismo siempre de la misma forma
     - ENRIQUECIMIENTO: agregar datos nuevos calculados a partir de los que hay
   Se puede ejecutar las veces que se quiera: borra y vuelve a crear las TRF_.
   ===================================================================== */

USE Jardineria_Staging;
GO

/* ---------------------------------------------------------------------
   PASO 1. TABLA DE APOYO: MAPA DE UBICACIONES  (normalizacion + enriquecimiento)
   En el origen la misma zona aparece escrita de muchas formas:
   "Islas Canarias" y "Canarias", "MA" y "CA" como region, "London" y "Londres",
   regiones vacias, etc. Esta tabla dice como debe quedar cada ciudad y le
   agrega la zona comercial (continente) a la que pertenece.
   --------------------------------------------------------------------- */
DROP TABLE IF EXISTS STG_MAPA_UBICACION;
GO
CREATE TABLE STG_MAPA_UBICACION (
  ciudad_origen  VARCHAR(50)  NOT NULL,   -- como viene escrita en el origen
  ciudad         VARCHAR(50)  NOT NULL,   -- como debe quedar
  region         VARCHAR(50)  NOT NULL,
  pais           VARCHAR(50)  NOT NULL,
  zona_comercial VARCHAR(20)  NOT NULL,
  CONSTRAINT PK_STG_MAPA_UBICACION PRIMARY KEY (ciudad_origen)
);
GO
INSERT INTO STG_MAPA_UBICACION (ciudad_origen, ciudad, region, pais, zona_comercial) VALUES
  (N'Madrid',                   N'Madrid',                   N'Comunidad de Madrid', N'Espa' + NCHAR(241) + N'a', N'Europa'),
  (N'Fuenlabrada',              N'Fuenlabrada',              N'Comunidad de Madrid', N'Espa' + NCHAR(241) + N'a', N'Europa'),
  (N'Getafe',                   N'Getafe',                   N'Comunidad de Madrid', N'Espa' + NCHAR(241) + N'a', N'Europa'),
  (N'Humanes',                  N'Humanes',                  N'Comunidad de Madrid', N'Espa' + NCHAR(241) + N'a', N'Europa'),
  (N'San Lorenzo del Escorial', N'San Lorenzo del Escorial', N'Comunidad de Madrid', N'Espa' + NCHAR(241) + N'a', N'Europa'),
  (N'Barcelona',                N'Barcelona',                N'Catalu' + NCHAR(241) + N'a', N'Espa' + NCHAR(241) + N'a', N'Europa'),
  (N'Montornes del valles',     N'Montorn' + NCHAR(232) + N's del Vall' + NCHAR(232) + N's', N'Catalu' + NCHAR(241) + N'a', N'Espa' + NCHAR(241) + N'a', N'Europa'),
  (N'Canarias',                 N'Canarias',                 N'Canarias',            N'Espa' + NCHAR(241) + N'a', N'Europa'),
  (N'Santa cruz de Tenerife',   N'Santa Cruz de Tenerife',   N'Canarias',            N'Espa' + NCHAR(241) + N'a', N'Europa'),
  (N'Sotogrande',               N'Sotogrande',               N'Andaluc' + NCHAR(237) + N'a', N'Espa' + NCHAR(241) + N'a', N'Europa'),
  (N'Talavera de la Reina',     N'Talavera de la Reina',     N'Castilla-La Mancha',  N'Espa' + NCHAR(241) + N'a', N'Europa'),
  (N'Paris',                    N'Par' + NCHAR(237) + N's',  N'Isla de Francia',     N'Francia',          N'Europa'),
  (N'London',                   N'Londres',                  N'Inglaterra',          N'Reino Unido',      N'Europa'),
  (N'Londres',                  N'Londres',                  N'Inglaterra',          N'Reino Unido',      N'Europa'),
  (N'Miami',                    N'Miami',                    N'Florida',             N'Estados Unidos',   N'Norteam' + NCHAR(233) + N'rica'),
  (N'New York',                 N'Nueva York',               N'Nueva York',          N'Estados Unidos',   N'Norteam' + NCHAR(233) + N'rica'),
  (N'San Francisco',            N'San Francisco',            N'California',          N'Estados Unidos',   N'Norteam' + NCHAR(233) + N'rica'),
  (N'Boston',                   N'Boston',                   N'Massachusetts',       N'Estados Unidos',   N'Norteam' + NCHAR(233) + N'rica'),
  (N'Sydney',                   N'S' + NCHAR(237) + N'dney', N'Nueva Gales del Sur', N'Australia',        N'Ocean' + NCHAR(237) + N'a'),
  (N'Tokyo',                    N'Tokio',                    N'Tokio',               N'Jap' + NCHAR(243) + N'n', N'Asia');
GO

/* ---------------------------------------------------------------------
   PASO 2. TIEMPO  (enriquecimiento)
   A cada fecha de pedido se le agregan: anio, semestre, trimestre, mes,
   nombre del mes, dia de la semana, si es fin de semana y "anio-mes".
   El dia de la semana se calcula contando los dias desde el 1 de enero
   de 1900, que fue lunes; asi no depende del idioma del servidor.
   --------------------------------------------------------------------- */
DROP TABLE IF EXISTS TRF_TIEMPO;
GO
CREATE TABLE TRF_TIEMPO (
  id_tiempo        INT          NOT NULL,
  fecha            DATE         NOT NULL,
  anio             SMALLINT     NOT NULL,
  semestre         TINYINT      NOT NULL,
  trimestre        TINYINT      NOT NULL,
  mes              TINYINT      NOT NULL,
  nombre_mes       VARCHAR(15)  NOT NULL,
  anio_mes         VARCHAR(7)   NOT NULL,
  dia              TINYINT      NOT NULL,
  dia_semana       TINYINT      NOT NULL,   -- 1 = lunes ... 7 = domingo
  nombre_dia       VARCHAR(10)  NOT NULL,
  es_fin_de_semana BIT          NOT NULL,
  CONSTRAINT PK_TRF_TIEMPO PRIMARY KEY (id_tiempo)
);
GO
INSERT INTO TRF_TIEMPO (id_tiempo, fecha, anio, semestre, trimestre, mes, nombre_mes, anio_mes,
                        dia, dia_semana, nombre_dia, es_fin_de_semana)
SELECT
  YEAR(f.fecha) * 10000 + MONTH(f.fecha) * 100 + DAY(f.fecha),
  f.fecha,
  YEAR(f.fecha),
  CASE WHEN MONTH(f.fecha) <= 6 THEN 1 ELSE 2 END,
  DATEPART(QUARTER, f.fecha),
  MONTH(f.fecha),
  CASE MONTH(f.fecha)
    WHEN 1 THEN 'Enero'   WHEN 2 THEN 'Febrero'    WHEN 3 THEN 'Marzo'
    WHEN 4 THEN 'Abril'   WHEN 5 THEN 'Mayo'       WHEN 6 THEN 'Junio'
    WHEN 7 THEN 'Julio'   WHEN 8 THEN 'Agosto'     WHEN 9 THEN 'Septiembre'
    WHEN 10 THEN 'Octubre' WHEN 11 THEN 'Noviembre' ELSE 'Diciembre'
  END,
  CAST(YEAR(f.fecha) AS VARCHAR(4)) + '-' + RIGHT('0' + CAST(MONTH(f.fecha) AS VARCHAR(2)), 2),
  DAY(f.fecha),
  f.dia_semana,
  CASE f.dia_semana
    WHEN 1 THEN 'Lunes' WHEN 2 THEN 'Martes' WHEN 3 THEN N'Mi' + NCHAR(233) + N'rcoles'
    WHEN 4 THEN 'Jueves' WHEN 5 THEN 'Viernes' WHEN 6 THEN N'S' + NCHAR(225) + N'bado' ELSE 'Domingo'
  END,
  CASE WHEN f.dia_semana >= 6 THEN 1 ELSE 0 END
FROM (SELECT DISTINCT fecha_pedido AS fecha,
             DATEDIFF(DAY, '19000101', fecha_pedido) % 7 + 1 AS dia_semana
      FROM STG_PEDIDO) AS f;
GO

/* ---------------------------------------------------------------------
   PASO 3. CATEGORIAS  (enriquecimiento: cuantos productos tiene cada una)
   --------------------------------------------------------------------- */
DROP TABLE IF EXISTS TRF_CATEGORIA;
GO
CREATE TABLE TRF_CATEGORIA (
  id_categoria       INT           NOT NULL,
  nombre_categoria   VARCHAR(50)   NOT NULL,
  descripcion        VARCHAR(255)  NULL,
  total_productos    INT           NOT NULL,
  CONSTRAINT PK_TRF_CATEGORIA PRIMARY KEY (id_categoria)
);
GO
INSERT INTO TRF_CATEGORIA (id_categoria, nombre_categoria, descripcion, total_productos)
SELECT c.id_categoria, c.nombre_categoria, c.descripcion,
       (SELECT COUNT(*) FROM STG_PRODUCTO AS p WHERE p.id_categoria = c.id_categoria)
FROM STG_CATEGORIA AS c;
GO

/* ---------------------------------------------------------------------
   PASO 4. PRODUCTOS  (enriquecimiento: margen y rango de precio)
   --------------------------------------------------------------------- */
DROP TABLE IF EXISTS TRF_PRODUCTO;
GO
CREATE TABLE TRF_PRODUCTO (
  id_producto        INT            NOT NULL,
  codigo_producto    VARCHAR(15)    NOT NULL,
  nombre_producto    VARCHAR(70)    NOT NULL,
  id_categoria       INT            NOT NULL,
  nombre_categoria   VARCHAR(50)    NOT NULL,
  proveedor          VARCHAR(50)    NOT NULL,
  dimensiones        VARCHAR(25)    NOT NULL,
  precio_venta       DECIMAL(15,2)  NOT NULL,
  precio_proveedor   DECIMAL(15,2)  NOT NULL,
  margen_unitario    DECIMAL(15,2)  NOT NULL,
  porcentaje_margen  DECIMAL(5,2)   NOT NULL,
  rango_precio       VARCHAR(25)    NOT NULL,
  CONSTRAINT PK_TRF_PRODUCTO PRIMARY KEY (id_producto)
);
GO
INSERT INTO TRF_PRODUCTO (id_producto, codigo_producto, nombre_producto, id_categoria, nombre_categoria,
                          proveedor, dimensiones, precio_venta, precio_proveedor, margen_unitario,
                          porcentaje_margen, rango_precio)
SELECT
  p.id_producto,
  UPPER(p.codigo_producto),                          -- normalizacion: codigos siempre en mayuscula
  p.nombre,
  p.id_categoria,
  c.nombre_categoria,
  ISNULL(p.proveedor, 'Sin proveedor'),               -- limpieza: no deja vacios
  ISNULL(p.dimensiones, 'No informado'),              -- limpieza: 62 productos sin dimensiones
  p.precio_venta,
  ISNULL(p.precio_proveedor, 0),
  p.precio_venta - ISNULL(p.precio_proveedor, 0),
  CAST(ROUND(100.0 * (p.precio_venta - ISNULL(p.precio_proveedor, 0)) / p.precio_venta, 2) AS DECIMAL(5,2)),
  CASE
    WHEN p.precio_venta < 10 THEN N'Econ' + NCHAR(243) + N'mico (menos de 10)'
    WHEN p.precio_venta < 50 THEN 'Medio (10 a 49)'
    ELSE 'Alto (50 o mas)'
  END
FROM STG_PRODUCTO AS p
JOIN STG_CATEGORIA AS c ON c.id_categoria = p.id_categoria;
GO

/* ---------------------------------------------------------------------
   PASO 5. CLIENTES  (limpieza + normalizacion + enriquecimiento)
   --------------------------------------------------------------------- */
DROP TABLE IF EXISTS TRF_CLIENTE;
GO
CREATE TABLE TRF_CLIENTE (
  id_cliente         INT            NOT NULL,
  nombre_cliente     VARCHAR(50)    NOT NULL,
  nombre_contacto    VARCHAR(61)    NOT NULL,
  ciudad             VARCHAR(50)    NOT NULL,
  region             VARCHAR(50)    NOT NULL,
  pais               VARCHAR(50)    NOT NULL,
  zona_comercial     VARCHAR(20)    NOT NULL,
  limite_credito     DECIMAL(15,2)  NOT NULL,
  segmento_credito   VARCHAR(10)    NOT NULL,
  id_empleado_rep    INT            NOT NULL,
  tiene_compras      BIT            NOT NULL,
  CONSTRAINT PK_TRF_CLIENTE PRIMARY KEY (id_cliente)
);
GO
INSERT INTO TRF_CLIENTE (id_cliente, nombre_cliente, nombre_contacto, ciudad, region, pais, zona_comercial,
                         limite_credito, segmento_credito, id_empleado_rep, tiene_compras)
SELECT
  cl.id_cliente,
  cl.nombre_cliente,
  ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(cl.nombre_contacto, '') + ' ' + ISNULL(cl.apellido_contacto, ''))), ''), 'Sin contacto'),
  ISNULL(m.ciudad, cl.ciudad),                         -- normalizacion por el mapa
  ISNULL(m.region, ISNULL(cl.region, 'Sin region')),
  ISNULL(m.pais, cl.pais),
  ISNULL(m.zona_comercial, 'Sin zona'),
  ISNULL(cl.limite_credito, 0),
  CASE
    WHEN ISNULL(cl.limite_credito, 0) < 10000 THEN 'Bajo'
    WHEN cl.limite_credito < 50000 THEN 'Medio'
    ELSE 'Alto'
  END,                                                 -- enriquecimiento: segmento
  cl.id_empleado_rep_ventas,
  CASE WHEN EXISTS (SELECT 1 FROM STG_PEDIDO AS pe WHERE pe.id_cliente = cl.id_cliente) THEN 1 ELSE 0 END
FROM STG_CLIENTE AS cl
LEFT JOIN STG_MAPA_UBICACION AS m ON m.ciudad_origen = cl.ciudad;
GO

/* ---------------------------------------------------------------------
   PASO 6. EMPLEADOS  (normalizacion + enriquecimiento: oficina y jefe)
   --------------------------------------------------------------------- */
DROP TABLE IF EXISTS TRF_EMPLEADO;
GO
CREATE TABLE TRF_EMPLEADO (
  id_empleado        INT            NOT NULL,
  nombre_completo    VARCHAR(152)   NOT NULL,
  puesto             VARCHAR(50)    NOT NULL,
  codigo_oficina     VARCHAR(10)    NOT NULL,
  ciudad_oficina     VARCHAR(50)    NOT NULL,
  region_oficina     VARCHAR(50)    NOT NULL,
  pais_oficina       VARCHAR(50)    NOT NULL,
  zona_comercial     VARCHAR(20)    NOT NULL,
  nombre_jefe        VARCHAR(152)   NOT NULL,
  CONSTRAINT PK_TRF_EMPLEADO PRIMARY KEY (id_empleado)
);
GO
INSERT INTO TRF_EMPLEADO (id_empleado, nombre_completo, puesto, codigo_oficina, ciudad_oficina,
                          region_oficina, pais_oficina, zona_comercial, nombre_jefe)
SELECT
  e.id_empleado,
  e.nombre + ' ' + e.apellido1 + ISNULL(' ' + e.apellido2, ''),
  ISNULL(e.puesto, 'Sin puesto'),
  o.codigo_oficina,
  ISNULL(m.ciudad, o.ciudad),
  ISNULL(m.region, ISNULL(o.region, 'Sin region')),
  ISNULL(m.pais, o.pais),
  ISNULL(m.zona_comercial, 'Sin zona'),
  ISNULL(j.nombre + ' ' + j.apellido1 + ISNULL(' ' + j.apellido2, ''), 'No tiene jefe')
FROM STG_EMPLEADO AS e
JOIN STG_OFICINA AS o ON o.id_oficina = e.id_oficina
LEFT JOIN STG_EMPLEADO AS j ON j.id_empleado = e.id_jefe
LEFT JOIN STG_MAPA_UBICACION AS m ON m.ciudad_origen = o.ciudad;
GO

/* ---------------------------------------------------------------------
   PASO 7. ESTADOS DEL PEDIDO  (enriquecimiento: si cuenta como venta)
   --------------------------------------------------------------------- */
DROP TABLE IF EXISTS TRF_ESTADO_PEDIDO;
GO
CREATE TABLE TRF_ESTADO_PEDIDO (
  estado             VARCHAR(15)  NOT NULL,
  es_venta_efectiva  BIT          NOT NULL,   -- 0 = el pedido fue rechazado
  CONSTRAINT PK_TRF_ESTADO_PEDIDO PRIMARY KEY (estado)
);
GO
INSERT INTO TRF_ESTADO_PEDIDO (estado, es_venta_efectiva)
SELECT DISTINCT estado, CASE WHEN estado = 'Rechazado' THEN 0 ELSE 1 END
FROM STG_PEDIDO;
GO

/* ---------------------------------------------------------------------
   PASO 8. VENTAS  (la base de la tabla de hechos)
   Une detalle + pedido + producto + cliente y calcula las medidas.
   - Limpieza: solo pasan lineas con cantidad > 0 y con pedido, producto
     y cliente existentes.
   - Enriquecimiento: total, costo, ganancia, descuento frente al precio de
     catalogo, marca de precio atipico, dias de entrega y entrega a tiempo.
   - Las fechas de los 7 pedidos marcados como inconsistentes en el script 02
     no se usan para calcular dias de entrega (quedan en NULL).
   --------------------------------------------------------------------- */
DROP TABLE IF EXISTS TRF_VENTAS;
GO
CREATE TABLE TRF_VENTAS (
  id_pedido            INT            NOT NULL,
  id_producto          INT            NOT NULL,
  numero_linea         SMALLINT       NOT NULL,
  id_tiempo            INT            NOT NULL,
  id_cliente           INT            NOT NULL,
  id_empleado          INT            NOT NULL,
  id_categoria         INT            NOT NULL,
  estado               VARCHAR(15)    NOT NULL,
  cantidad             INT            NOT NULL,
  precio_unidad        DECIMAL(15,2)  NOT NULL,
  precio_catalogo      DECIMAL(15,2)  NOT NULL,
  total_venta          DECIMAL(15,2)  NOT NULL,
  costo_total          DECIMAL(15,2)  NOT NULL,
  ganancia             DECIMAL(15,2)  NOT NULL,
  descuento_total      DECIMAL(15,2)  NOT NULL,   -- (precio catalogo - precio cobrado) x cantidad
  precio_atipico       BIT            NOT NULL,   -- 1 = el precio cobrado se aleja mas del 50 % del catalogo
  dias_entrega         INT            NULL,
  entregado_a_tiempo   BIT            NULL,
  CONSTRAINT PK_TRF_VENTAS PRIMARY KEY (id_pedido, id_producto)
);
GO
INSERT INTO TRF_VENTAS (id_pedido, id_producto, numero_linea, id_tiempo, id_cliente, id_empleado, id_categoria,
                        estado, cantidad, precio_unidad, precio_catalogo, total_venta, costo_total, ganancia,
                        descuento_total, precio_atipico, dias_entrega, entregado_a_tiempo)
SELECT
  d.id_pedido,
  d.id_producto,
  d.numero_linea,
  YEAR(pe.fecha_pedido) * 10000 + MONTH(pe.fecha_pedido) * 100 + DAY(pe.fecha_pedido),
  pe.id_cliente,
  cl.id_empleado_rep,
  p.id_categoria,
  pe.estado,
  d.cantidad,
  d.precio_unidad,
  p.precio_venta,
  d.cantidad * d.precio_unidad,
  d.cantidad * p.precio_proveedor,
  d.cantidad * (d.precio_unidad - p.precio_proveedor),
  d.cantidad * (p.precio_venta - d.precio_unidad),
  CASE WHEN ABS(d.precio_unidad - p.precio_venta) > p.precio_venta * 0.5 THEN 1 ELSE 0 END,
  CASE WHEN pe.fechas_inconsistentes = 0 AND pe.fecha_entrega IS NOT NULL
       THEN DATEDIFF(DAY, pe.fecha_pedido, pe.fecha_entrega) END,
  CASE WHEN pe.fechas_inconsistentes = 1 OR pe.fecha_entrega IS NULL THEN NULL
       WHEN pe.fecha_entrega <= pe.fecha_esperada THEN 1 ELSE 0 END
FROM STG_DETALLE_PEDIDO AS d
JOIN STG_PEDIDO   AS pe ON pe.id_pedido   = d.id_pedido
JOIN TRF_PRODUCTO AS p  ON p.id_producto  = d.id_producto
JOIN TRF_CLIENTE  AS cl ON cl.id_cliente  = pe.id_cliente
WHERE d.cantidad > 0;
GO

/* ---------------------------------------------------------------------
   PASO 9. RESUMEN DE LA TRANSFORMACION
   Esperado: TRF_TIEMPO 78 | TRF_CATEGORIA 5 | TRF_PRODUCTO 276 | TRF_CLIENTE 36
             TRF_EMPLEADO 31 | TRF_ESTADO_PEDIDO 3 | TRF_VENTAS 317
   --------------------------------------------------------------------- */
SELECT 'TRF_TIEMPO' AS tabla, COUNT(*) AS registros FROM TRF_TIEMPO
UNION ALL SELECT 'TRF_CATEGORIA', COUNT(*) FROM TRF_CATEGORIA
UNION ALL SELECT 'TRF_PRODUCTO', COUNT(*) FROM TRF_PRODUCTO
UNION ALL SELECT 'TRF_CLIENTE', COUNT(*) FROM TRF_CLIENTE
UNION ALL SELECT 'TRF_EMPLEADO', COUNT(*) FROM TRF_EMPLEADO
UNION ALL SELECT 'TRF_ESTADO_PEDIDO', COUNT(*) FROM TRF_ESTADO_PEDIDO
UNION ALL SELECT 'TRF_VENTAS', COUNT(*) FROM TRF_VENTAS;
GO

-- Ciudades del origen que no estan en el mapa (Esperado: ninguna fila)
SELECT 'cliente' AS origen, ciudad FROM STG_CLIENTE
WHERE ciudad NOT IN (SELECT ciudad_origen FROM STG_MAPA_UBICACION)
UNION ALL
SELECT 'oficina', ciudad FROM STG_OFICINA
WHERE ciudad NOT IN (SELECT ciudad_origen FROM STG_MAPA_UBICACION);
GO
