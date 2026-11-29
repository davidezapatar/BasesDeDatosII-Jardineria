/* =====================================================================
   SCRIPT 01 - CREAR LA BASE DE DATOS STAGING
   Evidencia de aprendizaje 3 - Proceso ETL Jardineria (paso 1: Extraccion)
   Autor: David Esteban Zapata Rodriguez
   Asignatura: Bases de Datos II (PREICA2602B020061)
   Motor: Microsoft SQL Server

   Requisito: la base de datos "jardineria" ya debe existir
   (se crea con el script 00_CreacionJardineria.sql).
   ===================================================================== */

USE master;
GO
IF DB_ID('Jardineria_Staging') IS NOT NULL
BEGIN
  ALTER DATABASE Jardineria_Staging SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
  DROP DATABASE Jardineria_Staging;
END
GO
CREATE DATABASE Jardineria_Staging;
GO
USE Jardineria_Staging;
GO

/* ---------------------------------------------------------------------
   FUNCION DE LIMPIEZA DE TEXTO
   1. Quita espacios al inicio y al final.
   2. Arregla letras dañadas por mala codificacion (ej: "DECÃ“" -> "DECÓ").
      Se usan los codigos NCHAR para que el script funcione sin importar
      como se guarde este archivo.
   3. Si el texto queda vacio ('') lo convierte en NULL.
   --------------------------------------------------------------------- */
CREATE FUNCTION dbo.fn_LimpiarTexto (@texto NVARCHAR(4000))
RETURNS NVARCHAR(4000)
AS
BEGIN
  DECLARE @t NVARCHAR(4000) = LTRIM(RTRIM(@texto));
  SET @t = REPLACE(@t, NCHAR(195) + NCHAR(161), NCHAR(225));   -- á
  SET @t = REPLACE(@t, NCHAR(195) + NCHAR(169), NCHAR(233));   -- é
  SET @t = REPLACE(@t, NCHAR(195) + NCHAR(173), NCHAR(237));   -- í
  SET @t = REPLACE(@t, NCHAR(195) + NCHAR(179), NCHAR(243));   -- ó
  SET @t = REPLACE(@t, NCHAR(195) + NCHAR(186), NCHAR(250));   -- ú
  SET @t = REPLACE(@t, NCHAR(195) + NCHAR(177), NCHAR(241));   -- ñ
  SET @t = REPLACE(@t, NCHAR(195) + NCHAR(188), NCHAR(252));   -- ü
  SET @t = REPLACE(@t, NCHAR(195) + NCHAR(168), NCHAR(232));   -- è
  SET @t = REPLACE(@t, NCHAR(195) + NCHAR(167), NCHAR(231));   -- ç
  SET @t = REPLACE(@t, NCHAR(195) + NCHAR(8216), NCHAR(209));  -- Ñ
  SET @t = REPLACE(@t, NCHAR(195) + NCHAR(8220), NCHAR(211));  -- Ó
  SET @t = REPLACE(@t, NCHAR(195) + NCHAR(8240), NCHAR(201));  -- É
  SET @t = REPLACE(@t, NCHAR(195) + NCHAR(353), NCHAR(218));   -- Ú
  SET @t = REPLACE(@t, NCHAR(194) + NCHAR(170), NCHAR(170));   -- ª
  SET @t = REPLACE(@t, NCHAR(194) + NCHAR(186), NCHAR(186));   -- º
  SET @t = LTRIM(RTRIM(@t));
  RETURN NULLIF(@t, N'');
END;
GO

/* ---------------------------------------------------------------------
   TABLAS STAGING
   - Llevan el prefijo STG_.
   - Guardan solo las columnas relevantes para el analisis de ventas.
   - Conservan los mismos identificadores de jardineria para poder
     rastrear cada registro hasta su origen.
   - No tienen llaves foraneas: el Staging es una zona de paso que se
     vacia y se vuelve a llenar en cada carga. La coherencia entre
     tablas se revisa con el script 03 de validacion.
   - fecha_carga dice cuando llego cada registro.
   --------------------------------------------------------------------- */

CREATE TABLE STG_OFICINA (
  id_oficina      INT          NOT NULL,
  codigo_oficina  VARCHAR(10)  NOT NULL,
  ciudad          VARCHAR(30)  NOT NULL,
  pais            VARCHAR(50)  NOT NULL,
  region          VARCHAR(50)  NULL,
  fecha_carga     DATETIME     NOT NULL CONSTRAINT DF_STG_OFICINA_fecha DEFAULT GETDATE(),
  CONSTRAINT PK_STG_OFICINA PRIMARY KEY (id_oficina)
);
GO

CREATE TABLE STG_EMPLEADO (
  id_empleado  INT          NOT NULL,
  nombre       VARCHAR(50)  NOT NULL,
  apellido1    VARCHAR(50)  NOT NULL,
  apellido2    VARCHAR(50)  NULL,
  puesto       VARCHAR(50)  NULL,
  id_oficina   INT          NOT NULL,
  id_jefe      INT          NULL,
  fecha_carga  DATETIME     NOT NULL CONSTRAINT DF_STG_EMPLEADO_fecha DEFAULT GETDATE(),
  CONSTRAINT PK_STG_EMPLEADO PRIMARY KEY (id_empleado)
);
GO

CREATE TABLE STG_CATEGORIA (
  id_categoria      INT           NOT NULL,
  nombre_categoria  VARCHAR(50)   NOT NULL,
  descripcion       VARCHAR(255)  NULL,
  fecha_carga       DATETIME      NOT NULL CONSTRAINT DF_STG_CATEGORIA_fecha DEFAULT GETDATE(),
  CONSTRAINT PK_STG_CATEGORIA PRIMARY KEY (id_categoria)
);
GO

CREATE TABLE STG_CLIENTE (
  id_cliente              INT            NOT NULL,
  nombre_cliente          VARCHAR(50)    NOT NULL,
  nombre_contacto         VARCHAR(30)    NULL,
  apellido_contacto       VARCHAR(30)    NULL,
  ciudad                  VARCHAR(50)    NOT NULL,
  region                  VARCHAR(50)    NULL,
  pais                    VARCHAR(50)    NULL,
  codigo_postal           VARCHAR(10)    NULL,
  id_empleado_rep_ventas  INT            NULL,
  limite_credito          DECIMAL(15,2)  NULL,
  fecha_carga             DATETIME       NOT NULL CONSTRAINT DF_STG_CLIENTE_fecha DEFAULT GETDATE(),
  CONSTRAINT PK_STG_CLIENTE PRIMARY KEY (id_cliente)
);
GO

CREATE TABLE STG_PRODUCTO (
  id_producto       INT            NOT NULL,
  codigo_producto   VARCHAR(15)    NOT NULL,
  nombre            VARCHAR(70)    NOT NULL,
  id_categoria      INT            NOT NULL,
  proveedor         VARCHAR(50)    NULL,
  dimensiones       VARCHAR(25)    NULL,
  precio_venta      DECIMAL(15,2)  NOT NULL,
  precio_proveedor  DECIMAL(15,2)  NULL,
  fecha_carga       DATETIME       NOT NULL CONSTRAINT DF_STG_PRODUCTO_fecha DEFAULT GETDATE(),
  CONSTRAINT PK_STG_PRODUCTO PRIMARY KEY (id_producto),
  CONSTRAINT UQ_STG_PRODUCTO_codigo UNIQUE (codigo_producto)
);
GO

CREATE TABLE STG_PEDIDO (
  id_pedido              INT          NOT NULL,
  fecha_pedido           DATE         NOT NULL,
  fecha_esperada         DATE         NOT NULL,
  fecha_entrega          DATE         NULL,
  estado                 VARCHAR(15)  NOT NULL,
  id_cliente             INT          NOT NULL,
  fechas_inconsistentes  BIT          NOT NULL,  -- 1 = las fechas no tienen sentido (ver analisis)
  fecha_carga            DATETIME     NOT NULL CONSTRAINT DF_STG_PEDIDO_fecha DEFAULT GETDATE(),
  CONSTRAINT PK_STG_PEDIDO PRIMARY KEY (id_pedido)
);
GO

-- La llave (id_pedido, id_producto) impide que una misma linea entre dos veces
CREATE TABLE STG_DETALLE_PEDIDO (
  id_pedido      INT            NOT NULL,
  id_producto    INT            NOT NULL,
  numero_linea   SMALLINT       NOT NULL,
  cantidad       INT            NOT NULL,
  precio_unidad  DECIMAL(15,2)  NOT NULL,
  fecha_carga    DATETIME       NOT NULL CONSTRAINT DF_STG_DETALLE_fecha DEFAULT GETDATE(),
  CONSTRAINT PK_STG_DETALLE_PEDIDO PRIMARY KEY (id_pedido, id_producto),
  CONSTRAINT CK_STG_DETALLE_cantidad CHECK (cantidad > 0)
);
GO

-- Tabla de control: guarda cuantos registros habia en el origen y cuantos llegaron
CREATE TABLE STG_CONTROL_CARGA (
  id_control          INT IDENTITY(1,1) NOT NULL,
  tabla_origen        VARCHAR(50)  NOT NULL,
  tabla_staging       VARCHAR(50)  NOT NULL,
  registros_origen    INT          NOT NULL,
  registros_staging   INT          NOT NULL,
  diferencia          INT          NOT NULL,
  observacion         VARCHAR(200) NULL,
  fecha_carga         DATETIME     NOT NULL CONSTRAINT DF_STG_CONTROL_fecha DEFAULT GETDATE(),
  CONSTRAINT PK_STG_CONTROL_CARGA PRIMARY KEY (id_control)
);
GO
