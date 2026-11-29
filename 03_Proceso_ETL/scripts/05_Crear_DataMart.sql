/* =====================================================================
   SCRIPT 05 - CREAR EL DATA MART FINAL (MODELO ESTRELLA)
   Evidencia de aprendizaje 3 - Proceso ETL Jardineria (paso 3: Carga)
   Autor: David Esteban Zapata Rodriguez
   Asignatura: Bases de Datos II (PREICA2602B020061)
   Motor: Microsoft SQL Server 2016 o superior

   Es el modelo estrella de la Evidencia 1 (FACT_VENTAS + 6 dimensiones)
   con columnas nuevas que vienen del enriquecimiento hecho en el script 04.
   Las columnas nuevas estan marcadas con "-- NUEVA".
   ===================================================================== */

USE master;
GO
IF DB_ID('Jardineria_DM') IS NOT NULL
BEGIN
  ALTER DATABASE Jardineria_DM SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
  DROP DATABASE Jardineria_DM;
END
GO
CREATE DATABASE Jardineria_DM;
GO
USE Jardineria_DM;
GO

/* ------------------------------ DIMENSIONES ------------------------------ */

CREATE TABLE DIM_TIEMPO (
  id_tiempo        INT          NOT NULL,   -- fecha como numero AAAAMMDD
  fecha            DATE         NOT NULL,
  anio             SMALLINT     NOT NULL,
  semestre         TINYINT      NOT NULL,
  trimestre        TINYINT      NOT NULL,
  mes              TINYINT      NOT NULL,
  nombre_mes       VARCHAR(15)  NOT NULL,
  anio_mes         VARCHAR(7)   NOT NULL,   -- NUEVA
  dia              TINYINT      NOT NULL,
  dia_semana       TINYINT      NOT NULL,   -- NUEVA (1 = lunes)
  nombre_dia       VARCHAR(10)  NOT NULL,   -- NUEVA
  es_fin_de_semana BIT          NOT NULL,   -- NUEVA
  CONSTRAINT PK_DIM_TIEMPO PRIMARY KEY (id_tiempo),
  CONSTRAINT UQ_DIM_TIEMPO_fecha UNIQUE (fecha)
);
GO

CREATE TABLE DIM_CATEGORIA (
  id_categoria         INT IDENTITY(1,1) NOT NULL,
  id_categoria_origen  INT            NOT NULL,
  nombre_categoria     VARCHAR(50)    NOT NULL,
  descripcion          VARCHAR(255)   NULL,
  total_productos      INT            NOT NULL,   -- NUEVA
  CONSTRAINT PK_DIM_CATEGORIA PRIMARY KEY (id_categoria),
  CONSTRAINT UQ_DIM_CATEGORIA_origen UNIQUE (id_categoria_origen)
);
GO

CREATE TABLE DIM_PRODUCTO (
  id_producto          INT IDENTITY(1,1) NOT NULL,
  id_producto_origen   INT            NOT NULL,
  codigo_producto      VARCHAR(15)    NOT NULL,
  nombre_producto      VARCHAR(70)    NOT NULL,
  nombre_categoria     VARCHAR(50)    NOT NULL,
  proveedor            VARCHAR(50)    NOT NULL,
  dimensiones          VARCHAR(25)    NOT NULL,
  precio_venta         DECIMAL(15,2)  NOT NULL,
  precio_proveedor     DECIMAL(15,2)  NOT NULL,
  margen_unitario      DECIMAL(15,2)  NOT NULL,   -- NUEVA
  porcentaje_margen    DECIMAL(5,2)   NOT NULL,   -- NUEVA
  rango_precio         VARCHAR(25)    NOT NULL,   -- NUEVA
  CONSTRAINT PK_DIM_PRODUCTO PRIMARY KEY (id_producto),
  CONSTRAINT UQ_DIM_PRODUCTO_origen UNIQUE (id_producto_origen)
);
GO

CREATE TABLE DIM_CLIENTE (
  id_cliente           INT IDENTITY(1,1) NOT NULL,
  id_cliente_origen    INT            NOT NULL,
  nombre_cliente       VARCHAR(50)    NOT NULL,
  nombre_contacto      VARCHAR(61)    NOT NULL,
  ciudad               VARCHAR(50)    NOT NULL,
  region               VARCHAR(50)    NOT NULL,
  pais                 VARCHAR(50)    NOT NULL,
  zona_comercial       VARCHAR(20)    NOT NULL,   -- NUEVA
  limite_credito       DECIMAL(15,2)  NOT NULL,
  segmento_credito     VARCHAR(10)    NOT NULL,   -- NUEVA
  CONSTRAINT PK_DIM_CLIENTE PRIMARY KEY (id_cliente),
  CONSTRAINT UQ_DIM_CLIENTE_origen UNIQUE (id_cliente_origen)
);
GO

CREATE TABLE DIM_EMPLEADO (
  id_empleado          INT IDENTITY(1,1) NOT NULL,
  id_empleado_origen   INT            NOT NULL,
  nombre_completo      VARCHAR(152)   NOT NULL,
  puesto               VARCHAR(50)    NOT NULL,
  oficina              VARCHAR(10)    NOT NULL,
  ciudad_oficina       VARCHAR(50)    NOT NULL,
  region_oficina       VARCHAR(50)    NOT NULL,   -- NUEVA
  pais_oficina         VARCHAR(50)    NOT NULL,
  zona_comercial       VARCHAR(20)    NOT NULL,   -- NUEVA
  nombre_jefe          VARCHAR(152)   NOT NULL,   -- NUEVA
  CONSTRAINT PK_DIM_EMPLEADO PRIMARY KEY (id_empleado),
  CONSTRAINT UQ_DIM_EMPLEADO_origen UNIQUE (id_empleado_origen)
);
GO

CREATE TABLE DIM_ESTADO_PEDIDO (
  id_estado          INT IDENTITY(1,1) NOT NULL,
  estado             VARCHAR(15)  NOT NULL,
  es_venta_efectiva  BIT          NOT NULL,   -- NUEVA
  CONSTRAINT PK_DIM_ESTADO_PEDIDO PRIMARY KEY (id_estado),
  CONSTRAINT UQ_DIM_ESTADO_PEDIDO_estado UNIQUE (estado)
);
GO

/* ---------------------------- TABLA DE HECHOS ---------------------------- */

CREATE TABLE FACT_VENTAS (
  id_venta            INT IDENTITY(1,1) NOT NULL,
  id_tiempo           INT            NOT NULL,
  id_producto         INT            NOT NULL,
  id_categoria        INT            NOT NULL,
  id_cliente          INT            NOT NULL,
  id_empleado         INT            NOT NULL,
  id_estado           INT            NOT NULL,
  numero_pedido       INT            NOT NULL,
  numero_linea        SMALLINT       NOT NULL,
  cantidad            INT            NOT NULL,
  precio_unidad       DECIMAL(15,2)  NOT NULL,
  total_venta         DECIMAL(15,2)  NOT NULL,
  costo_total         DECIMAL(15,2)  NOT NULL,
  ganancia            DECIMAL(15,2)  NOT NULL,
  descuento_total     DECIMAL(15,2)  NOT NULL,   -- NUEVA
  precio_atipico      BIT            NOT NULL,   -- NUEVA
  dias_entrega        INT            NULL,       -- NUEVA
  entregado_a_tiempo  BIT            NULL,       -- NUEVA
  CONSTRAINT PK_FACT_VENTAS PRIMARY KEY (id_venta),
  CONSTRAINT UQ_FACT_VENTAS_linea UNIQUE (numero_pedido, id_producto),   -- NUEVA: impide duplicados
  CONSTRAINT FK_FACT_TIEMPO    FOREIGN KEY (id_tiempo)    REFERENCES DIM_TIEMPO (id_tiempo),
  CONSTRAINT FK_FACT_PRODUCTO  FOREIGN KEY (id_producto)  REFERENCES DIM_PRODUCTO (id_producto),
  CONSTRAINT FK_FACT_CATEGORIA FOREIGN KEY (id_categoria) REFERENCES DIM_CATEGORIA (id_categoria),
  CONSTRAINT FK_FACT_CLIENTE   FOREIGN KEY (id_cliente)   REFERENCES DIM_CLIENTE (id_cliente),
  CONSTRAINT FK_FACT_EMPLEADO  FOREIGN KEY (id_empleado)  REFERENCES DIM_EMPLEADO (id_empleado),
  CONSTRAINT FK_FACT_ESTADO    FOREIGN KEY (id_estado)    REFERENCES DIM_ESTADO_PEDIDO (id_estado),
  CONSTRAINT CK_FACT_cantidad  CHECK (cantidad > 0)
);
GO

/* ------------------------- TABLA DE CONTROL DEL ETL ------------------------- */
-- Cada vez que se ejecuta la carga (script 06) se guarda cuantas filas
-- tiene cada tabla, para poder comparar una carga con otra.
CREATE TABLE ETL_CONTROL (
  id_control       INT IDENTITY(1,1) NOT NULL,
  numero_carga     INT           NOT NULL,
  tabla            VARCHAR(30)   NOT NULL,
  filas_staging    INT           NOT NULL,
  filas_data_mart  INT           NOT NULL,
  diferencia       INT           NOT NULL,
  fecha_carga      DATETIME      NOT NULL CONSTRAINT DF_ETL_CONTROL_fecha DEFAULT GETDATE(),
  CONSTRAINT PK_ETL_CONTROL PRIMARY KEY (id_control)
);
GO
