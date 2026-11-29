# Evidencia 2: Base de datos Staging

En esta actividad se creó la base `Jardineria_Staging`. Es una zona de paso donde se copian los datos útiles del origen y se limpian antes de llevarlos al data mart.

| Archivo | Qué hace |
|---|---|
| `EA2_GrupoIndividual_Staging_Jardineria.pdf` | Informe entregado |
| `scripts/01_Crear_Staging.sql` | Crea el Staging y sus tablas |
| `scripts/02_Cargar_Staging.sql` | Copia los datos del origen al Staging |
| `scripts/03_Validar_Staging.sql` | Revisa que los datos quedaran bien |
| `scripts/04_Backup_BK.sql` | Saca el BK del origen y del Staging |
| `scripts/05_DataMart_desde_Staging.sql` | Data mart corregido, cargado desde el Staging |

El script que crea la base origen está en la carpeta `00_Base_Datos_Origen`.
