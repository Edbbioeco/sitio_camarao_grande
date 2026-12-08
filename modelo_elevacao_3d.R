# Pacotes ----

library(sf)

library(tidyverse)

library(elevatr)

library(terra)

library(tidyterra)

library(lidR)

library(viridis)

# Shapefile do Sítio Camarão Grande ----

## Importar ----

scg <- sf::st_read("shapefile_sitio.shp")

## Visualizar ----

scg

ggplot() +
  geom_sf(data = scg, color = "black")

# Raster de altitude ----

## Baixar ratser ----

scg_alt <- elevatr::get_aws_terrain(locations = scg,
                                    z = 14,
                                    prj = scg |> sf::st_crs(),
                                    clip = "locations") |>
  terra::mask(scg) |>
  terra::crop(scg)

## Visualizar raster ----

scg_alt

ggplot() +
  tidyterra::geom_spatraster(data = scg_alt) +
  tidyterra::scale_fill_hypso_c(palette = "colombia_hypso",
                                direction = -1,
                                na.value = "transparent",
                                guide = guide_colourbar(
                                  title = "Altitud",
                                  title.vjust = 0.5,
                                  barheight = 20,
                                  barwidth = 2.5,
                                  frame.colour = "black"))
