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

scg_alt <- purrr::map(
  c("aws", "gl3", "gl1", "alos", "srtm15plus"),
  \(fonte){

    elevatr::get_aws_terrain(locations = scg,
                             z = 14,
                             prj = scg |> sf::st_crs(),
                             clip = "locations",
                             src = fonte) |>
      terra::mask(scg) |>
      terra::crop(scg)

    },
  .progress = TRUE) |>
  purrr::set_names(c("aws", "gl3", "gl1", "alos", "srtm15plus")) |>
  terra::rast()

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

# Criar modlo digital de evação 3D ----

## Criar modelo digital d elvação 3D ----

las_scg <- scg_alt |>
  terra::project(y = "EPSG:31985") |>
  terra::as.data.frame(xy = TRUE, na.rm = TRUE) |>
  dplyr::rename(z = 3) |>
  dplyr::mutate(Classification = 2L,
                ReturnNumber = 1L,
                NumberOfReturns = 1L) |>
  lidR::LAS(crs = sf::st_crs(31985))

## Visualizar ----

las_scg |>
  lidR::plot(color = "Z",
             pal = viridis::viridis(n = 100))
