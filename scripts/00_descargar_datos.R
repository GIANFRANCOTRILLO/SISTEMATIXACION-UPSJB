# 00_descargar_datos.R
# Descarga el recurso CSV del conjunto oficial de fallecidos por COVID-19 (MINSA).

paquetes <- c("httr", "jsonlite", "readr", "dplyr", "stringr", "janitor")
faltantes <- paquetes[!vapply(paquetes, requireNamespace, logical(1), quietly = TRUE)]
if (length(faltantes) > 0) install.packages(faltantes)

library(httr)
library(jsonlite)
library(readr)
library(dplyr)
library(stringr)
library(janitor)

# Operador auxiliar para valores nulos del JSON
`%||%` <- function(x, y) if (is.null(x)) y else x

# ID del conjunto de datos publicado por MINSA en Datos Abiertos.
dataset_id <- "b44c937b-7f6d-4165-be78-f7d55651ee28"
api_url <- paste0(
  "https://www.datosabiertos.gob.pe/api/3/action/package_show?id=",
  dataset_id
)

message("Consultando el catálogo de Datos Abiertos del Perú...")
respuesta <- GET(api_url, user_agent("Proyecto academico R COVID19"))
stop_for_status(respuesta)

metadata <- fromJSON(content(respuesta, as = "text", encoding = "UTF-8"),
                     simplifyVector = FALSE)

if (!isTRUE(metadata$success)) {
  stop("La API no devolvió metadatos válidos para el conjunto de datos.")
}

recursos <- metadata$result$resources
if (length(recursos) == 0) stop("El conjunto no presenta recursos descargables.")

# Prioriza recursos CSV; si el catálogo publica el archivo con otro formato,
# imprime los recursos disponibles para que se pueda seleccionar manualmente.
formatos <- tolower(vapply(recursos, function(x) x$format %||% "", character(1)))
urls <- vapply(recursos, function(x) x$url %||% "", character(1))
nombres <- vapply(recursos, function(x) x$name %||% "", character(1))

candidatos <- which(str_detect(formatos, "csv") |
                    str_detect(tolower(urls), "\\.csv($|\\?)") |
                    str_detect(tolower(nombres), "csv"))

if (length(candidatos) == 0) {
  print(data.frame(nombre = nombres, formato = formatos, url = urls))
  stop("No se encontró un recurso CSV automático. Revisa la tabla anterior y descarga el CSV manualmente en data/raw.")
}

# Si hay varios CSV, utiliza el recurso cuyo nombre/formato indique dataset,
# evitando diccionarios u hojas de metadatos.
idx <- candidatos[1]
preferidos <- candidatos[str_detect(tolower(nombres[candidatos]), "dataset|fallecid|covid")]
if (length(preferidos) > 0) idx <- preferidos[1]

url_descarga <- urls[idx]
if (is.na(url_descarga) || !nzchar(url_descarga)) stop("El recurso seleccionado no tiene URL.")

dir.create("data/raw", recursive = TRUE, showWarnings = FALSE)
destino <- file.path("data/raw", "fallecidos_covid19_minsa.csv")

message("Descargando: ", nombres[idx])
download.file(url_descarga, destino, mode = "wb", method = "libcurl", quiet = FALSE)

if (!file.exists(destino) || file.info(destino)$size == 0) {
  stop("La descarga no produjo un archivo válido.")
}

message("Archivo guardado en: ", destino)
message("Tamaño (MB): ", round(file.info(destino)$size / 1024^2, 2))

# Lectura preliminar para comprobar que el CSV es legible.
prueba <- read_csv(destino, n_max = 5, show_col_types = FALSE,
                   locale = locale(encoding = "UTF-8"))
message("Columnas detectadas:")
print(names(prueba))
message("Descarga finalizada. Ahora ejecuta scripts/01_analisis_covid19.R")
