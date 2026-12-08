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
                                    clip = "locations")
