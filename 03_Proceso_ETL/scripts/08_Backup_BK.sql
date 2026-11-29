/* =====================================================================
   SCRIPT 08 - BK (COPIA DE SEGURIDAD) DE LAS TRES BASES DE DATOS
   Evidencia de aprendizaje 3 - Proceso ETL Jardineria
   Autor: David Esteban Zapata Rodriguez

   Como no se escribe una carpeta, SQL Server guarda los .bak en su carpeta
   de copias de seguridad por defecto. La ultima consulta muestra la ruta.
   ===================================================================== */

USE master;
GO

BACKUP DATABASE jardineria
TO DISK = N'jardineria.bak'
WITH FORMAT, INIT, CHECKSUM, NAME = N'jardineria - origen';
GO

BACKUP DATABASE Jardineria_Staging
TO DISK = N'Jardineria_Staging.bak'
WITH FORMAT, INIT, CHECKSUM, NAME = N'Jardineria_Staging - staging transformado';
GO

BACKUP DATABASE Jardineria_DM
TO DISK = N'Jardineria_DM.bak'
WITH FORMAT, INIT, CHECKSUM, NAME = N'Jardineria_DM - data mart final';
GO

-- Comprobar que los tres archivos sirven para restaurar
RESTORE VERIFYONLY FROM DISK = N'jardineria.bak' WITH CHECKSUM;
RESTORE VERIFYONLY FROM DISK = N'Jardineria_Staging.bak' WITH CHECKSUM;
RESTORE VERIFYONLY FROM DISK = N'Jardineria_DM.bak' WITH CHECKSUM;
GO

-- Ver donde quedaron los archivos
SELECT TOP (3)
  s.database_name        AS base_de_datos,
  m.physical_device_name AS ruta_del_archivo,
  CAST(s.backup_size / 1048576.0 AS DECIMAL(10,2)) AS tamano_MB,
  s.backup_finish_date   AS fecha
FROM msdb.dbo.backupset AS s
JOIN msdb.dbo.backupmediafamily AS m ON m.media_set_id = s.media_set_id
WHERE s.database_name IN ('jardineria', 'Jardineria_Staging', 'Jardineria_DM')
ORDER BY s.backup_finish_date DESC;
GO
