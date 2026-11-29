/* =====================================================================
   DATA MART DE VENTAS - BASE DE DATOS JARDINERIA
   Modelo estrella
   Autor: David Esteban Zapata Rodriguez
   Asignatura: Bases de Datos II (PREICA2602B020061)
   Motor: Microsoft SQL Server (el mismo motor del script CreacionJardineria.sql)

   Antes de ejecutar este script debe existir la base de datos "jardineria"
   (se crea con el archivo CreacionJardineria.sql entregado por la docente).

   Partes del script:
     1. Crear la base de datos del data mart
     2. Crear las dimensiones
     3. Crear la tabla de hechos con sus llaves foraneas
     4. Cargar los datos desde jardineria (proceso ETL)
     5. Consultas que responden las tres preguntas
   ===================================================================== */

/* ---------------------------------------------------------------------
   1. CREAR LA BASE DE DATOS DEL DATA MART
   --------------------------------------------------------------------- */
USE master;
GO
IF DB_ID('Jardineria_DM') IS NOT NULL DROP DATABASE Jardineria_DM;
GO
CREATE DATABASE Jardineria_DM;
GO
USE Jardineria_DM;
GO

/* ---------------------------------------------------------------------
   2. DIMENSIONES
   --------------------------------------------------------------------- */

-- Dimension tiempo: guarda cada fecha en la que se hizo un pedido
CREATE TABLE DIM_TIEMPO (
  id_tiempo   INT          NOT NULL,   -- fecha en formato AAAAMMDD, ej: 20080315
  fecha       DATE         NOT NULL,
  anio        SMALLINT     NOT NULL,
  semestre    TINYINT      NOT NULL,
  trimestre   TINYINT      NOT NULL,
  mes         TINYINT      NOT NULL,
  nombre_mes  VARCHAR(15)  NOT NULL,
  dia         TINYINT      NOT NULL,
  CONSTRAINT PK_DIM_TIEMPO PRIMARY KEY (id_tiempo),
  CONSTRAINT UQ_DIM_TIEMPO_fecha UNIQUE (fecha)
);
GO

-- Dimension categoria: los tipos de producto (Ornamentales, Frutales...)
CREATE TABLE DIM_CATEGORIA (
  id_categoria         INT IDENTITY(1,1) NOT NULL,
  id_categoria_origen  INT           NOT NULL,   -- Id_Categoria en jardineria
  nombre_categoria     VARCHAR(50)   NOT NULL,
  descripcion          VARCHAR(255)  NULL,
  CONSTRAINT PK_DIM_CATEGORIA PRIMARY KEY (id_categoria),
  CONSTRAINT UQ_DIM_CATEGORIA_origen UNIQUE (id_categoria_origen)
);
GO

-- Dimension producto: cada articulo que vende la empresa
CREATE TABLE DIM_PRODUCTO (
  id_producto          INT IDENTITY(1,1) NOT NULL,
  id_producto_origen   INT            NOT NULL,  -- ID_producto en jardineria
  codigo_producto      VARCHAR(15)    NOT NULL,
  nombre_producto      VARCHAR(70)    NOT NULL,
  nombre_categoria     VARCHAR(50)    NOT NULL,
  proveedor            VARCHAR(50)    NULL,
  dimensiones          VARCHAR(25)    NULL,
  precio_venta         DECIMAL(15,2)  NOT NULL,
  precio_proveedor     DECIMAL(15,2)  NULL,
  CONSTRAINT PK_DIM_PRODUCTO PRIMARY KEY (id_producto),
  CONSTRAINT UQ_DIM_PRODUCTO_origen UNIQUE (id_producto_origen)
);
GO

-- Dimension cliente: quien compra
CREATE TABLE DIM_CLIENTE (
  id_cliente           INT IDENTITY(1,1) NOT NULL,
  id_cliente_origen    INT            NOT NULL,  -- ID_cliente en jardineria
  nombre_cliente       VARCHAR(50)    NOT NULL,
  nombre_contacto      VARCHAR(61)    NULL,
  ciudad               VARCHAR(50)    NOT NULL,
  region               VARCHAR(50)    NULL,
  pais                 VARCHAR(50)    NULL,
  limite_credito       DECIMAL(15,2)  NULL,
  CONSTRAINT PK_DIM_CLIENTE PRIMARY KEY (id_cliente),
  CONSTRAINT UQ_DIM_CLIENTE_origen UNIQUE (id_cliente_origen)
);
GO

-- Dimension empleado: el representante de ventas que atiende al cliente
CREATE TABLE DIM_EMPLEADO (
  id_empleado          INT IDENTITY(1,1) NOT NULL,
  id_empleado_origen   INT            NOT NULL,  -- ID_empleado en jardineria
  nombre_completo      VARCHAR(152)   NOT NULL,
  puesto               VARCHAR(50)    NULL,
  oficina              VARCHAR(10)    NOT NULL,
  ciudad_oficina       VARCHAR(30)    NOT NULL,
  pais_oficina         VARCHAR(50)    NOT NULL,
  CONSTRAINT PK_DIM_EMPLEADO PRIMARY KEY (id_empleado),
  CONSTRAINT UQ_DIM_EMPLEADO_origen UNIQUE (id_empleado_origen)
);
GO

-- Dimension estado del pedido: Entregado, Pendiente o Rechazado
CREATE TABLE DIM_ESTADO_PEDIDO (
  id_estado  INT IDENTITY(1,1) NOT NULL,
  estado     VARCHAR(15)  NOT NULL,
  CONSTRAINT PK_DIM_ESTADO_PEDIDO PRIMARY KEY (id_estado),
  CONSTRAINT UQ_DIM_ESTADO_PEDIDO_estado UNIQUE (estado)
);
GO

/* ---------------------------------------------------------------------
   3. TABLA DE HECHOS
   Cada fila = un producto dentro de un pedido (una linea de detalle_pedido)
   --------------------------------------------------------------------- */
CREATE TABLE FACT_VENTAS (
  id_venta        INT IDENTITY(1,1) NOT NULL,
  id_tiempo       INT            NOT NULL,
  id_producto     INT            NOT NULL,
  id_categoria    INT            NOT NULL,
  id_cliente      INT            NOT NULL,
  id_empleado     INT            NOT NULL,
  id_estado       INT            NOT NULL,
  numero_pedido   INT            NOT NULL,   -- ID_pedido en jardineria
  numero_linea    SMALLINT       NOT NULL,
  cantidad        INT            NOT NULL,
  precio_unidad   DECIMAL(15,2)  NOT NULL,
  total_venta     DECIMAL(15,2)  NOT NULL,   -- cantidad * precio_unidad
  costo_total     DECIMAL(15,2)  NOT NULL,   -- cantidad * precio_proveedor
  ganancia        DECIMAL(15,2)  NOT NULL,   -- total_venta - costo_total
  CONSTRAINT PK_FACT_VENTAS PRIMARY KEY (id_venta),
  CONSTRAINT FK_FACT_TIEMPO    FOREIGN KEY (id_tiempo)    REFERENCES DIM_TIEMPO (id_tiempo),
  CONSTRAINT FK_FACT_PRODUCTO  FOREIGN KEY (id_producto)  REFERENCES DIM_PRODUCTO (id_producto),
  CONSTRAINT FK_FACT_CATEGORIA FOREIGN KEY (id_categoria) REFERENCES DIM_CATEGORIA (id_categoria),
  CONSTRAINT FK_FACT_CLIENTE   FOREIGN KEY (id_cliente)   REFERENCES DIM_CLIENTE (id_cliente),
  CONSTRAINT FK_FACT_EMPLEADO  FOREIGN KEY (id_empleado)  REFERENCES DIM_EMPLEADO (id_empleado),
  CONSTRAINT FK_FACT_ESTADO    FOREIGN KEY (id_estado)    REFERENCES DIM_ESTADO_PEDIDO (id_estado),
  CONSTRAINT CK_FACT_cantidad  CHECK (cantidad > 0)
);
GO

/* ---------------------------------------------------------------------
   4. CARGA DE DATOS (ETL) DESDE LA BASE jardineria
   --------------------------------------------------------------------- */

-- 4.1 Tiempo: una fila por cada fecha de pedido distinta
INSERT INTO DIM_TIEMPO (id_tiempo, fecha, anio, semestre, trimestre, mes, nombre_mes, dia)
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
  DAY(f.fecha)
FROM (SELECT DISTINCT fecha_pedido AS fecha FROM jardineria.dbo.pedido) AS f;
GO

-- 4.2 Categoria
INSERT INTO DIM_CATEGORIA (id_categoria_origen, nombre_categoria, descripcion)
SELECT c.Id_Categoria, c.Desc_Categoria, CAST(c.descripcion_texto AS VARCHAR(255))
FROM jardineria.dbo.Categoria_producto AS c;
GO

-- 4.3 Producto (se corrige un caracter mal codificado "Âª" que trae la fuente)
INSERT INTO DIM_PRODUCTO (id_producto_origen, codigo_producto, nombre_producto, nombre_categoria,
                          proveedor, dimensiones, precio_venta, precio_proveedor)
SELECT p.ID_producto, p.CodigoProducto, REPLACE(p.nombre, 'Âª', 'ª'), c.Desc_Categoria,
       p.proveedor, p.dimensiones, p.precio_venta, p.precio_proveedor
FROM jardineria.dbo.producto AS p
JOIN jardineria.dbo.Categoria_producto AS c ON c.Id_Categoria = p.Categoria;
GO

-- 4.4 Cliente
INSERT INTO DIM_CLIENTE (id_cliente_origen, nombre_cliente, nombre_contacto, ciudad, region, pais, limite_credito)
SELECT cl.ID_cliente, cl.nombre_cliente,
       LTRIM(RTRIM(ISNULL(cl.nombre_contacto, '') + ' ' + ISNULL(cl.apellido_contacto, ''))),
       cl.ciudad, cl.region, cl.pais, cl.limite_credito
FROM jardineria.dbo.cliente AS cl;
GO

-- 4.5 Empleado (se une con oficina para saber donde trabaja)
INSERT INTO DIM_EMPLEADO (id_empleado_origen, nombre_completo, puesto, oficina, ciudad_oficina, pais_oficina)
SELECT e.ID_empleado,
       LTRIM(RTRIM(e.nombre + ' ' + e.apellido1 + ' ' + ISNULL(e.apellido2, ''))),
       e.puesto, o.Descripcion, o.ciudad, o.pais
FROM jardineria.dbo.empleado AS e
JOIN jardineria.dbo.oficina AS o ON o.ID_oficina = e.ID_oficina;
GO

-- 4.6 Estado del pedido
INSERT INTO DIM_ESTADO_PEDIDO (estado)
SELECT DISTINCT pe.estado FROM jardineria.dbo.pedido AS pe;
GO

-- 4.7 Hechos: se buscan las llaves de cada dimension usando el id de origen
INSERT INTO FACT_VENTAS (id_tiempo, id_producto, id_categoria, id_cliente, id_empleado, id_estado,
                         numero_pedido, numero_linea, cantidad, precio_unidad,
                         total_venta, costo_total, ganancia)
SELECT
  t.id_tiempo, dp.id_producto, dc.id_categoria, dcl.id_cliente, de.id_empleado, des.id_estado,
  d.ID_pedido, d.numero_linea, d.cantidad, d.precio_unidad,
  d.cantidad * d.precio_unidad,
  d.cantidad * ISNULL(p.precio_proveedor, 0),
  d.cantidad * d.precio_unidad - d.cantidad * ISNULL(p.precio_proveedor, 0)
FROM jardineria.dbo.detalle_pedido AS d
JOIN jardineria.dbo.pedido   AS pe ON pe.ID_pedido   = d.ID_pedido
JOIN jardineria.dbo.producto AS p  ON p.ID_producto  = d.ID_producto
JOIN jardineria.dbo.cliente  AS cl ON cl.ID_cliente  = pe.ID_cliente
JOIN DIM_TIEMPO        AS t   ON t.fecha                 = pe.fecha_pedido
JOIN DIM_PRODUCTO      AS dp  ON dp.id_producto_origen   = d.ID_producto
JOIN DIM_CATEGORIA     AS dc  ON dc.id_categoria_origen  = p.Categoria
JOIN DIM_CLIENTE       AS dcl ON dcl.id_cliente_origen   = pe.ID_cliente
JOIN DIM_EMPLEADO      AS de  ON de.id_empleado_origen   = cl.ID_empleado_rep_ventas
JOIN DIM_ESTADO_PEDIDO AS des ON des.estado              = pe.estado;
GO

/* ---------------------------------------------------------------------
   5. CONSULTAS QUE RESPONDEN LAS TRES PREGUNTAS DEL DATA MART
   --------------------------------------------------------------------- */

-- Pregunta 1: ¿Cual es el producto mas vendido? (por unidades vendidas)
SELECT TOP (5)
  p.codigo_producto,
  p.nombre_producto,
  SUM(f.cantidad)    AS unidades_vendidas,
  SUM(f.total_venta) AS dinero_vendido
FROM FACT_VENTAS AS f
JOIN DIM_PRODUCTO AS p ON p.id_producto = f.id_producto
GROUP BY p.codigo_producto, p.nombre_producto
ORDER BY unidades_vendidas DESC;
GO

-- Pregunta 2a: ¿Cual es la categoria con mas productos? (productos del catalogo)
SELECT
  c.nombre_categoria,
  COUNT(p.id_producto) AS cantidad_productos
FROM DIM_CATEGORIA AS c
LEFT JOIN DIM_PRODUCTO AS p ON p.nombre_categoria = c.nombre_categoria
GROUP BY c.nombre_categoria
ORDER BY cantidad_productos DESC;
GO

-- Pregunta 2b: categoria con mas productos distintos vendidos (desde la tabla de hechos)
SELECT
  c.nombre_categoria,
  COUNT(DISTINCT f.id_producto) AS productos_distintos_vendidos,
  SUM(f.cantidad)               AS unidades_vendidas
FROM FACT_VENTAS AS f
JOIN DIM_CATEGORIA AS c ON c.id_categoria = f.id_categoria
GROUP BY c.nombre_categoria
ORDER BY productos_distintos_vendidos DESC;
GO

-- Pregunta 3: ¿Cual es el año con mas ventas?
SELECT
  t.anio,
  COUNT(DISTINCT f.numero_pedido) AS numero_pedidos,
  SUM(f.cantidad)                 AS unidades_vendidas,
  SUM(f.total_venta)              AS dinero_vendido
FROM FACT_VENTAS AS f
JOIN DIM_TIEMPO AS t ON t.id_tiempo = f.id_tiempo
GROUP BY t.anio
ORDER BY dinero_vendido DESC;
GO
