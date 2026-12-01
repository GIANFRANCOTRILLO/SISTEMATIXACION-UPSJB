# 01_analisis_covid19.R
# Análisis descriptivo de defunciones registradas por COVID-19: Perú e Ica.

paquetes <- c("readr", "dplyr", "stringr", "janitor", "ggplot2",
              "lubridate", "tidyr", "scales")
faltantes <- paquetes[!vapply(paquetes, requireNamespace, logical(1), quietly = TRUE)]
if (length(faltantes) > 0) install.packages(faltantes)

library(readr)
library(dplyr)
library(stringr)
library(janitor)
library(ggplot2)
library(lubridate)
library(tidyr)
library(scales)

archivo <- "data/raw/fallecidos_covid19_minsa.csv"
if (!file.exists(archivo)) {
  stop("No se encuentra la base. Ejecuta primero scripts/00_descargar_datos.R")
}

datos_originales <- read_csv(archivo, show_col_types = FALSE,
                             guess_max = 100000,
                             locale = locale(encoding = "UTF-8"))
datos <- clean_names(datos_originales)

message("Columnas de la base:")
print(names(datos))

# Busca la primera columna que coincida con los nombres habituales.
buscar_columna <- function(nombres_posibles, disponibles) {
  encontrada <- intersect(nombres_posibles, disponibles)
  if (length(encontrada) == 0) return(NA_character_)
  encontrada[1]
}

col_depto <- buscar_columna(
  c("departamento", "departamento_fallecimiento", "region"), names(datos))
col_sexo <- buscar_columna(c("sexo", "genero"), names(datos))
col_edad <- buscar_columna(c("edad", "edad_fallecido", "edad_anios"), names(datos))
col_fecha <- buscar_columna(
  c("fecha_fallecimiento", "fecha_defuncion", "fecha", "fecha_corte"),
  names(datos))

requeridas <- c(departamento = col_depto, sexo = col_sexo,
                edad = col_edad, fecha = col_fecha)
if (any(is.na(requeridas))) {
  print(requeridas)
  stop(paste(
    "No se reconocieron todas las columnas necesarias.",
    "Compara los nombres impresos arriba con la ficha del MINSA",
    "y ajusta los candidatos en buscar_columna()."
  ))
}

# Estandarización básica de variables analíticas.
analisis <- datos %>%
  mutate(
    departamento_std = str_to_upper(str_squish(as.character(.data[[col_depto]]))),
    sexo_std = str_to_upper(str_squish(as.character(.data[[col_sexo]]))),
    edad_num = suppressWarnings(as.numeric(as.character(.data[[col_edad]]))),
    fecha_txt = as.character(.data[[col_fecha]])
  )

# Conversión de fecha con formatos frecuentes.
analisis$fecha <- suppressWarnings(as.Date(parse_date_time(
  analisis$fecha_txt,
  orders = c("ymd", "dmy", "mdy", "ymd HMS", "dmy HMS", "mdy HMS"),
  quiet = TRUE
)))

# Filtra Ica y prepara año y grupo de edad.
analisis <- analisis %>%
  mutate(
    anio = year(fecha),
    grupo_edad = case_when(
      is.na(edad_num) ~ "Sin dato",
      edad_num < 18 ~ "0-17",
      edad_num < 30 ~ "18-29",
      edad_num < 45 ~ "30-44",
      edad_num < 60 ~ "45-59",
      edad_num < 75 ~ "60-74",
      edad_num >= 75 ~ "75 a más"
    )
  )

ica <- analisis %>%
  filter(str_detect(departamento_std, "^ICA$|^ICA\\s"))

if (nrow(ica) == 0) {
  message("No se detectaron registros de Ica con el nombre normalizado.")
  message("Valores de departamento encontrados:")
  print(sort(unique(analisis$departamento_std)))
  stop("Revisa la codificación del departamento en la base.")
}

dir.create("resultados/graficos", recursive = TRUE, showWarnings = FALSE)
dir.create("resultados/tablas", recursive = TRUE, showWarnings = FALSE)
dir.create("data/processed", recursive = TRUE, showWarnings = FALSE)

# Resúmenes descriptivos.
resumen_nacional <- analisis %>%
  summarise(registros_nacionales = n(),
            edad_media = mean(edad_num, na.rm = TRUE),
            edad_mediana = median(edad_num, na.rm = TRUE))

resumen_ica <- ica %>%
  summarise(registros_ica = n(),
            edad_media = mean(edad_num, na.rm = TRUE),
            edad_mediana = median(edad_num, na.rm = TRUE))

comparacion <- tibble(
  ambito = c("Perú", "Ica"),
  registros = c(nrow(analisis), nrow(ica))
) %>%
  mutate(porcentaje_del_total_nacional =
           registros / nrow(analisis) * 100)

por_anio_ica <- ica %>%
  filter(!is.na(anio)) %>%
  count(anio, name = "registros") %>%
  arrange(anio)

por_sexo_ica <- ica %>%
  mutate(sexo_std = if_else(is.na(sexo_std) | sexo_std == "",
                            "SIN DATO", sexo_std)) %>%
  count(sexo_std, name = "registros") %>%
  mutate(porcentaje = registros / sum(registros) * 100) %>%
  arrange(desc(registros))

por_edad_ica <- ica %>%
  count(grupo_edad, name = "registros") %>%
  mutate(porcentaje = registros / sum(registros) * 100) %>%
  arrange(factor(grupo_edad,
                 levels = c("0-17", "18-29", "30-44", "45-59",
                            "60-74", "75 a más", "Sin dato")))

# Exportación de tablas.
write_csv(comparacion, "resultados/tablas/comparacion_peru_ica.csv")
write_csv(por_anio_ica, "resultados/tablas/defunciones_ica_por_anio.csv")
write_csv(por_sexo_ica, "resultados/tablas/defunciones_ica_por_sexo.csv")
write_csv(por_edad_ica, "resultados/tablas/defunciones_ica_por_grupo_edad.csv")
write_csv(resumen_nacional, "resultados/tablas/resumen_nacional.csv")
write_csv(resumen_ica, "resultados/tablas/resumen_ica.csv")

# Gráfico 1: registros por año en Ica.
if (nrow(por_anio_ica) > 0) {
  g1 <- ggplot(por_anio_ica, aes(x = anio, y = registros)) +
    geom_line(linewidth = 0.9, color = "#176B87") +
    geom_point(size = 2, color = "#176B87") +
    scale_x_continuous(breaks = pretty_breaks()) +
    scale_y_continuous(labels = comma) +
    labs(title = "Defunciones registradas por COVID-19 en Ica",
         subtitle = "Distribución anual según fecha de fallecimiento",
         x = "Año", y = "Número de registros",
         caption = "Fuente: MINSA, Datos Abiertos. Elaboración propia.") +
    theme_minimal(base_size = 12)
  ggsave("resultados/graficos/01_defunciones_ica_por_anio.png",
         g1, width = 9, height = 5, dpi = 300)
}

# Gráfico 2: distribución por sexo.
g2 <- ggplot(por_sexo_ica, aes(x = reorder(sexo_std, registros),
                               y = registros)) +
  geom_col(fill = "#2A9D8F") +
  coord_flip() +
  scale_y_continuous(labels = comma) +
  labs(title = "Defunciones registradas por sexo en Ica",
       x = "Sexo registrado", y = "Número de registros",
       caption = "Fuente: MINSA, Datos Abiertos. Elaboración propia.") +
  theme_minimal(base_size = 12)
ggsave("resultados/graficos/02_defunciones_ica_por_sexo.png",
       g2, width = 8, height = 5, dpi = 300)

# Gráfico 3: distribución por grupo etario.
g3 <- ggplot(por_edad_ica, aes(x = factor(
  grupo_edad, levels = c("0-17", "18-29", "30-44", "45-59",
                         "60-74", "75 a más", "Sin dato")),
  y = registros)) +
  geom_col(fill = "#E76F51") +
  scale_y_continuous(labels = comma) +
  labs(title = "Defunciones registradas por grupo de edad en Ica",
       x = "Grupo de edad (años)", y = "Número de registros",
       caption = "Fuente: MINSA, Datos Abiertos. Elaboración propia.") +
  theme_minimal(base_size = 12)
ggsave("resultados/graficos/03_defunciones_ica_por_edad.png",
       g3, width = 9, height = 5, dpi = 300)

# Gráfico 4: comparación de conteos (no tasas).
g4 <- ggplot(comparacion, aes(x = ambito, y = registros, fill = ambito)) +
  geom_col(show.legend = FALSE) +
  scale_y_continuous(labels = comma) +
  labs(title = "Registros de defunción: Perú e Ica",
       subtitle = "Conteos absolutos; Ica forma parte del total nacional",
       x = NULL, y = "Número de registros",
       caption = "Fuente: MINSA, Datos Abiertos. Elaboración propia.") +
  theme_minimal(base_size = 12)
ggsave("resultados/graficos/04_comparacion_peru_ica.png",
       g4, width = 8, height = 5, dpi = 300)

# Guarda una versión reducida de las variables utilizadas.
write_csv(
  analisis %>% select(departamento_std, sexo_std, edad_num, fecha, anio, grupo_edad),
  "data/processed/variables_analisis.csv"
)

cat("\nANÁLISIS FINALIZADO\n")
cat("Registros nacionales:", nrow(analisis), "\n")
cat("Registros del departamento de Ica:", nrow(ica), "\n")
cat("Porcentaje de Ica sobre el total nacional:",
    round(nrow(ica) / nrow(analisis) * 100, 2), "%\n")
cat("Edad media en Ica:", round(mean(ica$edad_num, na.rm = TRUE), 1), "años\n")
cat("Revisa las carpetas resultados/tablas y resultados/graficos.\n")
