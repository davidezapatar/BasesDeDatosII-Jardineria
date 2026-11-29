/* =====================================================================
   SCRIPT 04 - SACAR EL BK (COPIA DE SEGURIDAD) DE LAS DOS BASES DE DATOS
   Evidencia de aprendizaje 2 - Base de datos Staging de Jardineria
   Autor: David Esteban Zapata Rodriguez

   Como no se escribe una carpeta, SQL Server guarda los archivos .bak
   en su carpeta de copias de seguridad por defecto. La ultima consulta
   de este script muestra la ruta exacta donde quedaron.
   ===================================================================== */

USE master;
GO

-- BK de la base de datos origen
BACKUP DATABASE jardineria
TO DISK = N'jardineria.bak'
WITH FORMAT, INIT, CHECKSUM,
     NAME = N'jardineria - Copia completa',
     DESCRIPTION = N'Base de datos origen Jardineria';
GO

-- BK de la base de datos Staging
BACKUP DATABASE Jardineria_Staging
TO DISK = N'Jardineria_Staging.bak'
WITH FORMAT, INIT, CHECKSUM,
     NAME = N'Jardineria_Staging - Copia completa',
     DESCRIPTION = N'Base de datos Staging de Jardineria';
GO

-- Comprobar que los dos archivos .bak se pueden restaurar (no restaura nada, solo revisa)
RESTORE VERIFYONLY FROM DISK = N'jardineria.bak' WITH CHECKSUM;
RESTORE VERIFYONLY FROM DISK = N'Jardineria_Staging.bak' WITH CHECKSUM;
GO

-- Ver donde quedaron guardados los archivos .bak
SELECT TOP (2)
  s.database_name           AS base_de_datos,
  m.physical_device_name    AS ruta_del_archivo,
  CAST(s.backup_size / 1048576.0 AS DECIMAL(10,2)) AS tamano_MB,
  s.backup_finish_date      AS fecha
FROM msdb.dbo.backupset AS s
JOIN msdb.dbo.backupmediafamily AS m ON m.media_set_id = s.media_set_id
WHERE s.database_name IN ('jardineria', 'Jardineria_Staging')
ORDER BY s.backup_finish_date DESC;
GO
