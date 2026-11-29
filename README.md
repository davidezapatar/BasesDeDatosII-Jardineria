# Bases de Datos II: Data Mart de Ventas de Jardinería

Este repositorio reúne todas las actividades de la materia Bases de Datos II. Las actividades se hicieron sobre la base de datos Jardinería, una empresa que vende plantas y herramientas para el jardín.

El proyecto sigue un solo camino. Primero se diseñó un modelo estrella para analizar las ventas. Después se creó una base de datos Staging para copiar y limpiar los datos. Luego se construyó un proceso ETL que lleva los datos hasta el data mart final. Al final se hicieron pruebas para medir la calidad de los datos.

- Autor: David Esteban Zapata Rodríguez
- Asignatura: Bases de Datos II (PREICA2602B020061)
- Docente: Carolina Márquez
- Institución: Institución Universitaria Digital de Antioquia
- Año: 2026

## Estructura del repositorio

| Carpeta | Actividad | Qué contiene |
|---|---|---|
| `00_Base_Datos_Origen` | Base de datos del curso | Script que crea la base `jardineria` con sus datos |
| `01_Modelo_Estrella` | Evidencia 1 | Informe, diagrama del modelo estrella y script del data mart |
| `02_Base_Datos_Staging` | Evidencia 2 | Informe y scripts que crean y llenan el Staging |
| `03_Proceso_ETL` | Evidencia 3 | Informe, modelo estrella final y scripts del proceso ETL |
| `04_Pruebas_Calidad_Datos` | Evidencia 4 | Script de pruebas de calidad y sus resultados |
| `05_Copias_de_Seguridad` | Evidencias 2, 3 y 4 | Cómo sacar los BK de las bases de datos |
| `06_Entrega_Final` | Evidencia 4 | Documento de entrega con la portada y el enlace |

## Cómo ejecutar todo el proyecto

Se necesita SQL Server y SQL Server Management Studio. Los scripts se abren y se ejecutan en este orden:

1. `00_Base_Datos_Origen/CreacionJardineria.sql`
2. `03_Proceso_ETL/scripts/01_Crear_Staging.sql` hasta `07_Validar_y_Analizar_DataMart.sql`, en orden
3. `04_Pruebas_Calidad_Datos/09_Pruebas_Calidad_Datos.sql`
4. `03_Proceso_ETL/scripts/08_Backup_BK.sql`, para sacar los BK con todo incluido

Los scripts de la carpeta `03_Proceso_ETL` son la versión final. Los de `01_Modelo_Estrella` y `02_Base_Datos_Staging` se guardan tal como se entregaron en cada evidencia.

## Resultados principales

- El producto más vendido es el Thymus Vulgaris, con 961 unidades.
- La categoría con más productos es Ornamentales, con 154.
- El año con más ventas en dinero fue 2008, con 118.558.
- La empresa vendió 217.038 pero ganó solo 22. La causa son 7 ventas con precios atípicos.
- Las pruebas de calidad encontraron 8 errores y 4 advertencias en el origen. Después del ETL todas las pruebas del Staging pasan. En el data mart pasan 10 y quedan 2 advertencias que debe revisar la empresa.
