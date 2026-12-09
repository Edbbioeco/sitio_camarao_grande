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
  rgee::sf_as_ee() |>
  (\(x) x$geometry()$bounds())()

geometria

## Baixar ----

raster_uso <- purrr::map(
  1985:2025,
  \(periodo){

    url <- ee$ImageCollection("projects/mapbiomas-public/assets/brazil/lulc/v1")$
      filter(ee$Filter$eq("collection_id", 11))$
      filter(ee$Filter$eq("year", periodo))$
      first()$
      select("classification")$
      getDownloadURL(
        list(
          region = geometria,
          scale = 30,
          crs = "EPSG:4326",
          format = "GEO_TIFF"
        )
      )

    arquivo <- tempfile(fileext = ".tif")

    download.file(url, arquivo, mode = "wb", quiet = TRUE)

    terra::rast(arquivo) |>
      terra::mask(sitio) |>
      terra::toMemory()

  },
  .progress = TRUE) |>
  setNames(1985:2025 |> as.character())

## Visualizar ----

raster_uso

purrr::imap(raster_uso,
            \(raster, ano){

              ggplot() +
                tidyterra::geom_spatraster(data = raster) +
                scale_fill_viridis_c(option = "turbo",
                                     na.value = "transparent") +
                labs(title = ano)

            },
            .progress = TRUE)

## Transformar os dados em categóricos ----

raster_uso <- purrr::map(
  raster_uso,
  \(raster){

    raster |>
      tidyterra::rename(uso = 1) |>
      tidyterra::mutate(uso = uso |> as.character())

  },
  .progress = TRUE)

raster_uso

purrr::imap(raster_uso,
            \(raster, ano){

              ggplot() +
                tidyterra::geom_spatraster(data = raster) +
                scale_fill_viridis_d(option = "turbo",
                                     na.translate = FALSE) +
                labs(title = ano)

            },
            .progress = TRUE)

## Settar cores e funções ----

### Cores ----

source("https://raw.githubusercontent.com/Edbbioeco/mapbiomas_classes/main/cor_classes_funcao.R")

cores <- purrr::map(raster_uso,
                    ~vetorizar_cores(classes = .x |>
                                       terra::expanse(byValue = TRUE) |>
                                       dplyr::pull(value)),
                    .progress = TRUE)

cores

purrr::imap(raster_uso,
            \(raster, ano){

              ggplot() +
                tidyterra::geom_spatraster(data = raster) +
                scale_fill_manual(na.translate = FALSE,
                                  values = cores[[ano]]) +
                labs(title = ano)

            },
            .progress = TRUE)

### Nomes ----

source("https://raw.githubusercontent.com/Edbbioeco/mapbiomas_classes/main/nome_classe_funcao.R")

nomes <- purrr::map(raster_uso,
                    ~vetorizar_classes(classes = .x |>
                                         terra::expanse(byValue = TRUE) |>
                                         dplyr::pull(value)),
                    .progress = TRUE)

nomes

purrr::imap(raster_uso,
            \(raster, ano){

              ggplot() +
                tidyterra::geom_spatraster(data = raster) +
                scale_fill_manual(na.translate = FALSE,
                                  values = cores[[ano]],
                                  labels = nomes[[ano]]) +
                labs(title = ano)

            },
            .progress = TRUE)

# Altitude ----

## Baixar ----

scg_alt <- terra::rast("/vsicurl/https://copernicus-dem-30m.s3.amazonaws.com/Copernicus_DSM_COG_10_S09_00_W036_00_DEM/Copernicus_DSM_COG_10_S09_00_W036_00_DEM.tif") |>
  terra::crop(sitio) |>
  terra::mask(sitio)

## Visualizar ----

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

# Efeito da altitude ----

## transformar as coordenadas dos pixels em shapefile ----

sf_alt <- scg_alt |>
  terra::as.points(na.rm = TRUE) |>
  sf::st_as_sf() |>
  dplyr::rename("Altitude" = 1)

sf_alt

ggplot() +
  geom_sf(data = sf_alt, aes(fill = Altitude),
          shape = 21,
          color = "black",
          size = 5,
          stroke = 1) +
  tidyterra::scale_fill_hypso_c(palette = "colombia_hypso",
                                direction = -1,
                                na.value = "transparent",
                                guide = guide_colourbar(
                                  title = "Altitud",
                                  title.vjust = 0.5,
                                  barheight = 20,
                                  barwidth = 2.5,
                                  frame.colour = "black"))

## Transformar as informações dos rasters ----

raster_uso_trat <- purrr::pmap(
  list(raster_uso,
       purrr::map(nomes,
                  \(classes){

                    classes|> names()

                    },
                  .progress = TRUE),
       nomes),
  \(raster, codigo, classe){

    raster |>
      tidyterra::mutate(
        dplyr::across(.cols = dplyr::everything(),
                      .fns = \(tif){

                        factor(tif,
                               levels = codigo,
                               labels = classe)

                        }
                      )
        )

    },
  .progress = TRUE)

raster_uso_trat

purrr::imap(raster_uso_trat,
            \(raster, ano){

              ggplot() +
                tidyterra::geom_spatraster(data = raster) +
                scale_fill_manual(na.translate = FALSE,
                                  values = cores[[ano]] |>
                                    unname() |>
                                    purrr::set_names(nomes[[ano]])) +
                labs(title = ano)

            },
            .progress = TRUE)

## Extrair os valores ----

df_valores <- sf_alt |>
  dplyr::bind_cols(raster_uso_trat |>
                     terra::rast() |>
                     terra::extract(sf_alt)) |>
  tidyr::drop_na() |>
  sf::st_drop_geometry() |>
  tidyr::pivot_longer(cols = dplyr::where(is.factor),
                      names_to = "Ano",
                      values_to = "Classe")

df_valores

df_valores |> dplyr::glimpse()

## Gráficos ----

### Gráfico de disprsão para cada ano ----

purrr::map(
  1985:2025 |> as.character(),
  \(ano){

    df_valores |>
      dplyr::filter(Ano == ano) |>
      ggplot(aes(Classe, Altitude)) +
      ggbeeswarm::geom_quasirandom(size = 5) +
      labs(title = ano) +
      theme_classic() +
      theme(axis.text = element_text(size = 20, color = "black"),
            axis.title = element_text(size = 20, color = "black"),
            plot.title = element_text(size = 30, color = "black"),
            axis.line = element_line(color = "black", linewidth = 1))

    },
  .progress = TRUE) |>
  purrr::set_names(1985:2025 |> as.character())

### Valores mínimos, médios e máximos ----

df_valores_trat <- df_valores |>
  dplyr::summarise(Mínima = Altitude |> min(),
                   Média = Altitude |> mean(),
                   Máxima = Altitude |> max(),
                   .by = c(Ano, Classe)) |>
  tidyr::pivot_longer(cols = dplyr::where(is.numeric),
                      names_to = "Tipo",
                      values_to = "Altitude") |>
  dplyr::mutate(Ano = Ano |> as.numeric())

df_valores_trat

df_valores_trat |>
  ggplot(aes(Ano, Altitude, color = Tipo)) +
  geom_line(linewidth = 1) +
  scale_color_manual(breaks = c("Mínima",
                                "Média",
                                "Máxima"),
                     values = c("green4",
                                "black",
                                "red")) +
  geom_vline(xintercept = -Inf, linewidth = 1, color = "black") +
  labs(color = NULL) +
  facet_wrap(~Classe, scales = "free_x") +
  theme_classic() +
  theme(axis.text = element_text(size = 20, color = "black"),
        axis.title = element_text(size = 20, color = "black"),
        plot.title = element_text(size = 30, color = "black"),
        legend.text = element_text(size = 35, color = "black"),
        legend.position = c(0.8, 0.2),
        axis.line = element_line(color = "black", linewidth = 1),
        strip.text = element_text(size = 30, color = "black"),
        strip.background = element_rect(color = "black", linewidth = 2, fill = "gray"))

