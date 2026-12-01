# COVID-19 en el Perú: análisis descriptivo con énfasis en Ica

**Proyecto académico de Estadística aplicada a Ciencias de la Salud**  
Herramientas: R, RStudio, Git y GitHub.

## 1. Objetivo

Desarrollar un análisis descriptivo de los registros oficiales de defunciones asociadas a COVID-19 en el Perú, con énfasis en el departamento de Ica. Se describirá la distribución temporal, por sexo y por grupos de edad, y se comparará el número de registros de Ica con el total nacional.

> **Alcance importante:** el conjunto principal de este repositorio es el registro de fallecidos por COVID-19 del MINSA. Por tanto, este proyecto analiza defunciones registradas, no todos los contagios ni la letalidad poblacional. Para calcular tasas de mortalidad se necesitarían denominadores poblacionales por año y territorio.

## 2. Fuente de datos

- Ministerio de Salud (MINSA), Plataforma Nacional de Datos Abiertos: [Fallecidos por COVID-19](https://www.datosabiertos.gob.pe/dataset/fallecidos-por-covid-19-ministerio-de-salud-minsa).
- El script `scripts/00_descargar_datos.R` consulta el catálogo de datos abiertos y descarga el recurso CSV disponible en el conjunto de datos.
- La base se descarga al ejecutar el script; no se incluye una copia de los microdatos en este repositorio.

La ficha oficial describe registros con variables de sexo, edad y ubicación geográfica. La disponibilidad y los nombres de columnas pueden cambiar; por ello el script muestra las columnas encontradas y requiere revisión si la fuente cambia su formato.

## 3. Estructura

```text
COVID19_PERU_ICA/
├── data/
│   ├── raw/                 # Archivo original descargado (no se versiona)
│   └── processed/           # Datos procesados
├── scripts/
│   ├── 00_descargar_datos.R
│   └── 01_analisis_covid19.R
├── resultados/
│   ├── graficos/
│   └── tablas/
├── README.md
├── COVID19_PERU_ICA.Rproj
└── .gitignore
```

## 4. Cómo ejecutar en RStudio

1. Descarga o clona este repositorio.
2. Abre `COVID19_PERU_ICA.Rproj` en RStudio.
3. Ejecuta `scripts/00_descargar_datos.R`.
4. Revisa en la consola las columnas detectadas y el archivo descargado.
5. Ejecuta `scripts/01_analisis_covid19.R`.
6. Revisa las tablas CSV y los gráficos PNG generados en `resultados/`.

### Paquetes utilizados

El script instala, si hace falta, los paquetes `httr`, `jsonlite`, `readr`, `dplyr`, `stringr`, `janitor`, `ggplot2`, `lubridate`, `tidyr` y `scales`.

## 5. Preguntas de análisis

- ¿Cómo se distribuyen temporalmente las defunciones registradas por COVID-19 en el Perú?
- ¿Qué proporción de los registros nacionales corresponde al departamento de Ica?
- ¿Cómo se distribuyen los registros de Ica según sexo?
- ¿Qué grupos etarios concentran más registros de defunción en Ica?
- ¿Cómo cambia la distribución de registros de Ica a través del tiempo?

## 6. Consideraciones metodológicas

- Una fila del conjunto puede representar un registro individual de defunción; verificar la ficha técnica y los identificadores antes de asumirlo.
- Los resultados dependen de la fecha de corte y de los criterios de clasificación de defunción aplicados por el MINSA.
- Los conteos absolutos no equivalen a tasas ni permiten comparar riesgo entre departamentos sin considerar el tamaño y estructura de sus poblaciones.
- Los datos faltantes se identifican y se excluyen únicamente de los cálculos que requieren la variable ausente.
- No se deben interpretar asociaciones descriptivas como relaciones causales.

## 7. Autoría y uso

Proyecto académico elaborado para práctica de análisis estadístico con RStudio. Citar al MINSA como fuente de los datos originales y respetar la licencia indicada en la ficha del conjunto de datos.
