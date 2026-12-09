# Pacotes ----

library(sf)

library(tidyverse)

library(rgee)

library(terra)

library(tidyterra)

library(magick)

library(landscapemetrics)

library(ggview)

library(gganimate)

# Shapefile do sítio ----

## Importar ----

sitio <- sf::st_read("shapefile_sitio.shp")

## Visualizar ----

sitio

ggplot() +
  geom_sf(data = sitio, color = "black", linewidth = 1)

# Baixar e recortar rasters de uso e cobertura do solo ----

## Iniciar Google Earth Enginee ----

rgee::ee_Initialize(project = Sys.getenv("gee_id"),
                    drive = TRUE)

## Extrair geometrias ----

geometria <- sitio |>
  sf::st_as_sf() |>
  rgee::sf_as_ee() %>%
  .$geometry()

geometria
