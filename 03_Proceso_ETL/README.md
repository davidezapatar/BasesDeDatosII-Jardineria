# Evidencia 3: Proceso ETL y carga del data mart final

En esta actividad se unió todo en un proceso ETL. Primero se extraen los datos del origen al Staging. Después se transforman con limpieza, normalización y enriquecimiento. Por último se cargan en el data mart final.

| Archivo | Paso | Qué hace |
|---|---|---|
| `scripts/01_Crear_Staging.sql` | Extracción | Crea el Staging |
| `scripts/02_Extraer_a_Staging.sql` | Extracción | Copia los datos al Staging |
| `scripts/03_Validar_Extraccion.sql` | Extracción | Verifica lo extraído |
| `scripts/04_Transformar_en_Staging.sql` | Transformación | Crea el mapa de ubicaciones y las tablas TRF_ |
| `scripts/05_Crear_DataMart.sql` | Carga | Crea el data mart final |
| `scripts/06_Cargar_DataMart.sql` | Carga | Carga incremental de dimensiones y hechos |
| `scripts/07_Validar_y_Analizar_DataMart.sql` | Verificación | Pruebas de la carga y análisis |
| `scripts/08_Backup_BK.sql` | Respaldo | BK de las tres bases de datos |

También están el informe entregado (`EA3_GrupoIndividual_ProcesoETL.pdf`) y el diagrama del modelo estrella final (`ModeloEstrella_Final.png`).
