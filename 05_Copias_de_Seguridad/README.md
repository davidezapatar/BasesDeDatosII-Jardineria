# Copias de seguridad (BK)

Un BK es una copia completa de una base de datos en un archivo `.bak`. Sirve para recuperar la base tal como estaba.

Los archivos `.bak` se crean en SQL Server con estos scripts:

| Script | Bases de datos que respalda |
|---|---|
| `03_Proceso_ETL/scripts/08_Backup_BK.sql` | `jardineria`, `Jardineria_Staging` y `Jardineria_DM` |
| `02_Base_Datos_Staging/scripts/04_Backup_BK.sql` | `jardineria` y `Jardineria_Staging` (versión de la Evidencia 2) |

El script 08 ya incluye la tabla de pruebas de calidad, porque esa tabla queda dentro de `Jardineria_DM`. Para tener el BK con los resultados de calidad, primero se ejecuta el script 09 y después el 08.

Los archivos `.bak` no se guardan en este repositorio. Son archivos binarios que cambian cada vez que se saca una copia, y Git está hecho para guardar código y documentos. Con los scripts de este repositorio cualquier persona puede crear las tres bases y sacar sus BK en pocos minutos.
