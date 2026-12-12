# Export static JSON assets for the eDNA Expeditions static dashboard.
#
# Run from the root of the original Shiny app (iobis/edna-dashboard), e.g.
#   cd /data/shiny/shinyapps/edna-dashboard && Rscript export_data.R /tmp/edna-export
#
# Writes:
#   <out>/index.json                 global metadata, site list, stats, localities
#   <out>/sites.geojson              site polygons
#   <out>/sites/<slug>/species.json  species gallery (group, IUCN, reads, image, info)
#   <out>/sites/<slug>/sequences.json per species ASV table (species popup)
#   <out>/sites/<slug>/taxonomy.json taxonomy table
#   <out>/sites/<slug>/barplot.json  taxonomic composition per sample
#   <out>/sites/<slug>/diversity.json alpha and beta (PCoA) diversity
#   <out>/sites/<slug>/samples.json  samples and blanks
#   <out>/sites/<slug>/climate.json  thermal risk, projected SST, historical SST

suppressPackageStartupMessages({
  library(arrow)
  library(dplyr)
  library(tidyr)
  library(stringr)
  library(jsonlite)
})

args <- commandArgs(trailingOnly = TRUE)
out <- if (length(args) > 0) args[1] else "static-export"
dir.create(file.path(out, "sites"), recursive = TRUE, showWarnings = FALSE)

write_out <- function(x, path) {
  jsonlite::write_json(x, file.path(out, path), auto_unbox = TRUE, digits = NA,
                       na = "null", null = "null", dataframe = "rows")
}

# Same cleaning as the Shiny app uses for file names in data/sites_data
cleanst <- function(string) {
  gsub(" ", "_", stringi::stri_trans_general(gsub("[[:punct:]]", "", tolower(string)), "Latin-ASCII"))
}

# ---- Sites and samples ----
message("Sites metadata...")
generated <- jsonlite::read_json("https://raw.githubusercontent.com/iobis/edna-tracker-data/data/generated.json")
excluded <- "Sanganeb Marine National Park and Dungonab Bay – Mukkawar Island Marine National Park"
sites_meta <- bind_rows(lapply(generated$sites, function(x) {
  tibble(name = x$name, slug = x$simplified_name, url = x$url)
})) %>% filter(name != excluded) %>% arrange(name)

samples_raw <- generated$samples
samples <- tibble(
  site = sapply(samples_raw, function(x) x$parent_area_name),
  name = sapply(samples_raw, function(x) x$name),
  blank = sapply(samples_raw, function(x) isTRUE(x$blank)),
  date = sapply(samples_raw, function(x) if (is.null(x$event_begin)) NA_character_ else substr(x$event_begin, 1, 10)),
  station = sapply(samples_raw, function(x) if (is.null(x$station)) NA_character_ else x$station),
  area = sapply(samples_raw, function(x) if (is.null(x$area_name)) NA_character_ else x$area_name),
  volume = sapply(samples_raw, function(x) if (is.null(x$size)) NA_real_ else as.numeric(x$size)),
  concentration = sapply(samples_raw, function(x) {
    v <- if (length(x$dnas) > 0) x$dnas[[1]]$concentration else NULL
    if (is.null(v)) NA_real_ else as.numeric(v)
  }),
  lon = sapply(samples_raw, function(x) if (is.null(x$area_longitude)) NA_real_ else as.numeric(x$area_longitude)),
  lat = sapply(samples_raw, function(x) if (is.null(x$area_latitude)) NA_real_ else as.numeric(x$area_latitude))
)
sample_stats <- readRDS("data/supporting_data/sample_stats.rds")
samples <- samples %>%
  left_join(sample_stats, by = c("name" = "materialSampleID")) %>%
  mutate(species = replace_na(species, 0L))

sites_info <- read.table("data/sites_description.txt", header = TRUE)
site_stats <- readRDS("data/supporting_data/sites_stats.rds")
front_images <- as.data.frame(data.table::fread("data/front-images.txt"))
general <- jsonlite::read_json("data/supporting_data/general_description.json")

geo <- jsonlite::read_json("data/supporting_data/sites.geojson")
geo$features <- Filter(function(f) f$properties$name %in% sites_meta$name, geo$features)
geo$features <- lapply(geo$features, function(f) {
  f$properties <- list(name = f$properties$name)
  f
})
geo_bbox <- function(nm) {
  f <- Filter(function(f) f$properties$name == nm, geo$features)
  if (length(f) == 0) return(NULL)
  xy <- matrix(unlist(f[[1]]$geometry$coordinates), ncol = 2, byrow = TRUE)
  c(min(xy[, 1]), min(xy[, 2]), max(xy[, 1]), max(xy[, 2]))
}
jsonlite::write_json(geo, file.path(out, "sites.geojson"), auto_unbox = TRUE, digits = 5)

stats_for <- function(site) {
  s <- site_stats %>% filter(higherGeography == site)
  if (nrow(s) == 0) return(NULL)
  list(species = s$unique_species, fish = s$unique_fish, mammals = s$unique_mammals,
       sharks = ceiling(s$unique_sharks), turtles = s$unique_turtles, threatened = s$unique_iucn)
}

site_list <- lapply(seq_len(nrow(sites_meta)), function(i) {
  nm <- sites_meta$name[i]
  info <- sites_info[sites_info$name == nm, ]
  sa <- samples %>% filter(site == nm)
  bbox <- geo_bbox(nm)
  imgs <- front_images[front_images$site == nm, c("image_url", "caption", "credits")]
  list(
    name = nm, slug = sites_meta$slug[i],
    url = if (nrow(info) > 0) info$url[1] else sites_meta$url[i],
    whs = if (nrow(info) > 0) basename(info$url[1]) else basename(sites_meta$url[i]),
    description = if (nrow(info) > 0) info$description[1] else "",
    firstDate = if (nrow(sa) > 0) min(sa$date, na.rm = TRUE) else NULL,
    nSamples = nrow(sa),
    bbox = bbox,
    stats = stats_for(nm),
    csv = paste0("https://obis-edna-lists.s3.amazonaws.com/lists/csv/",
                 gsub(" ", "_", stringi::stri_trans_general(gsub("[[:punct:]]", "_", tolower(nm)), "Latin-ASCII")), ".csv"),
    images = lapply(seq_len(nrow(imgs)), function(j) list(src = imgs$image_url[j], caption = imgs$caption[j], credits = imgs$credits[j]))
  )
})

overall <- site_stats %>% filter(!higherGeography %in% sites_meta$name)
groups <- read.csv("data/supporting_data/groups.csv", strip.white = TRUE)
group_labels <- groups %>% distinct(group, label)

localities <- samples %>%
  filter(site %in% sites_meta$name, !is.na(lon)) %>%
  select(name, area, station, site, lon, lat)

write_out(list(
  title = general$title[[1]],
  description = general$description[[1]],
  startDate = "2022-09-16",
  nSamples = nrow(samples),
  stats = if (nrow(overall) > 0) list(species = overall$unique_species[1], fish = overall$unique_fish[1],
    mammals = overall$unique_mammals[1], sharks = ceiling(overall$unique_sharks[1]),
    turtles = overall$unique_turtles[1], threatened = overall$unique_iucn[1]) else NULL,
  groups = group_labels,
  sites = site_list,
  localities = localities,
  allImages = lapply(seq_len(nrow(front_images)), function(j) list(src = front_images$image_url[j], caption = front_images$caption[j], credits = front_images$credits[j], site = front_images$site[j]))
), "index.json")
message("Unmatched overall stats rows: ", paste(overall$higherGeography, collapse = "; "))

# ---- Occurrence-derived data ----
message("Reading occurrences...")
occ_ds <- open_dataset("data/output/occurrence.parquet")
occ <- occ_ds %>%
  filter(taxonRank == "species") %>%
  select(higherGeography, scientificName, scientificNameID, valid_AphiaID, phylum, class, order,
         organismQuantity, materialSampleID, locality, target_gene, identificationRemarks, DNA_sequence) %>%
  collect()

group_lookup <- setNames(groups$group, paste(groups$rank, groups$taxon, sep = "_"))
occ <- occ %>% mutate(group = coalesce(
  unname(group_lookup[paste("class", class, sep = "_")]),
  unname(group_lookup[paste("order", order, sep = "_")]),
  unname(group_lookup[paste("phylum", phylum, sep = "_")])
))

# Vectorised version of extract_info() from R/get_species_information.R
nohit <- str_detect(occ$identificationRemarks, "No VSEARCH hits at 0.97 identity")
conf <- str_extract(occ$identificationRemarks, "(?<=confidences\\s)([\\d\\.]+;?)+")
occ$Confidence <- str_remove(str_extract(conf, "[^;]+$"), "\\.$")
occ$ID <- ifelse(nohit, NA, str_extract(occ$identificationRemarks, "(?<=hits\\s)[^,]+"))
occ$Identity <- ifelse(nohit, NA, str_extract(occ$identificationRemarks, "(?<=identities\\s)[^,]+"))

redlist <- read.csv("data/supporting_data/redlist.csv")
colnames(redlist)[1] <- "scientificName"
redlist <- redlist %>% distinct(scientificName, .keep_all = TRUE)

images <- as.data.frame(data.table::fread("data/proc_images.txt")) %>% distinct(species, .keep_all = TRUE)
fishbase <- readRDS("data/fishbase.rds")$core_info %>% distinct(Species, .keep_all = TRUE)
vernacular <- data.table::fread("data/supporting_data/vernacularname.txt")

sp_codes <- occ %>%
  distinct(scientificName, scientificNameID, valid_AphiaID) %>%
  mutate(scientificNameID = sub(".*:", "", scientificNameID)) %>%
  group_by(scientificName) %>%
  summarise(aphia = first(scientificNameID), accepted = first(valid_AphiaID), .groups = "drop")

credits_str <- function(creator, publisher, src) {
  parts <- c(ifelse(creator == "", "", paste0("Creator: ", creator)),
             ifelse(publisher == "", "", paste0("Publisher: ", publisher)),
             ifelse(src == "", "", paste0("Source: ", src)))
  paste(parts[parts != ""], collapse = " | ")
}

climate_species <- read_parquet("data/species_sites_risk_full.parquet")
climate_sites <- read_parquet("data/sites_sst_all.parquet")
climate_hist <- suppressWarnings(data.table::fread("data/climate_historical.txt"))

r2 <- function(x) round(x, 2)

for (i in seq_len(nrow(sites_meta))) {
  nm <- sites_meta$name[i]
  slug <- sites_meta$slug[i]
  file_key <- cleanst(nm)
  message("Site: ", nm)
  dir.create(file.path(out, "sites", slug), showWarnings = FALSE)
  so <- occ %>% filter(higherGeography == nm)

  # Species gallery list, ordered by reads
  sp <- so %>%
    group_by(scientificName, group) %>%
    summarise(reads = sum(organismQuantity), .groups = "drop") %>%
    arrange(desc(reads)) %>%
    left_join(redlist, by = "scientificName") %>%
    left_join(sp_codes, by = "scientificName") %>%
    filter(scientificName %in% images$species)

  species_out <- lapply(seq_len(nrow(sp)), function(j) {
    s <- sp$scientificName[j]
    im <- images[images$species == s, ]
    fb <- fishbase[fishbase$Species == s, ]
    vn <- vernacular[taxonID %in% sp$accepted[j]]
    vn <- vn[order(-(vn$language == "ENG"), -vn$isPreferredName)]
    common <- unique(vn$vernacularName)
    if (length(common) > 10) common <- common[1:10]
    en <- vn[language == "ENG"]
    common_en <- if (nrow(en) > 0) en$vernacularName[1] else NULL
    fb_link <- NULL
    if (nrow(fb) > 0 && fb$source %in% c("FishBase", "SeaLifeBase")) {
      base <- if (fb$source == "FishBase") "https://www.fishbase.org/summary/" else "https://www.sealifebase.org/summary/"
      fb_link <- list(source = fb$source, id = fb$SpecCode, url = paste0(base, gsub(" ", "-", s), ".html"))
    }
    list(
      name = s, group = sp$group[j], reads = sp$reads[j], iucn = sp$category[j],
      aphia = sp$aphia[j], accepted = sp$accepted[j],
      img = if (nrow(im) > 0 && im$image_url != "") im$image_url else NULL,
      alt = if (nrow(im) > 0 && im$alt_url != "") im$alt_url else "images/placeholders/general.webp",
      credits = if (nrow(im) > 0) credits_str(im$creator, im$publisher, im$image_url_old) else "",
      common = as.list(common),
      commonEn = common_en,
      info = if (nrow(fb) > 0 && !is.na(fb$Comments)) fb$Comments else NULL,
      infoSource = if (nrow(fb) > 0) fb$source else NULL,
      external = fb_link
    )
  })
  write_out(species_out, file.path("sites", slug, "species.json"))

  # ASV table per species (species popup)
  seqs <- so %>%
    group_by(scientificName, DNA_sequence) %>%
    summarise(
      samples = paste(unique(materialSampleID), collapse = ","),
      localities = paste(unique(locality), collapse = ","),
      target_gene = paste(unique(target_gene), collapse = ","),
      reads = sum(organismQuantity),
      rdp_confidences = paste(unique(Confidence), collapse = ","),
      vsearch_identity = if (all(is.na(Identity))) NA_character_ else paste(Identity, collapse = ","),
      ncbi = paste(unique(ID), collapse = ","),
      .groups = "drop"
    ) %>% arrange(scientificName, desc(reads))
  seq_list <- split(select(seqs, -scientificName), seqs$scientificName)
  write_out(seq_list, file.path("sites", slug, "sequences.json"))

  # Taxonomy table
  tax <- read_parquet(file.path("data/sites_data", paste0(file_key, ".parquet")))
  write_out(tax, file.path("sites", slug, "taxonomy.json"))

  # Bar plot: {rank: {reads: [...], abundance: [...]}}
  bp <- read_parquet(file.path("data/sites_data", paste0(file_key, "_barplot.parquet")))
  bp_out <- lapply(split(bp, bp$rank), function(r) {
    lapply(split(r, r$plot_type), function(t) {
      t %>% transmute(taxon = taxonLevel, location = locationID, sample = materialSampleID, value = reads)
    })
  })
  write_out(bp_out, file.path("sites", slug, "barplot.json"))

  # Diversity
  dv <- readRDS(file.path("data/sites_data", paste0(file_key, "_divmetrics.rds")))
  dv_out <- lapply(dv, function(lvl) {
    alpha <- lvl$alpha %>% transmute(sample = materialSampleID, location = locationID,
      Observed, Chao1 = r2(Chao1), Shannon = r2(Shannon), Simpson = round(Simpson, 4))
    beta <- lapply(lvl$beta, function(b) {
      c1 <- grep("PCoA1", colnames(b), value = TRUE)
      c2 <- grep("PCoA2", colnames(b), value = TRUE)
      list(xLabel = c1, yLabel = c2,
           points = tibble(sample = b$materialSampleID, location = b$locationID,
                           x = round(b[[c1]], 4), y = round(b[[c2]], 4)))
    })
    list(alpha = alpha, beta = beta)
  })
  write_out(dv_out, file.path("sites", slug, "diversity.json"))

  # Samples
  sa <- samples %>% filter(site == nm) %>%
    select(name, station, area, date, volume, concentration, species, blank) %>% arrange(name)
  write_out(sa, file.path("sites", slug, "samples.json"))

  # Climate
  cs <- climate_species %>%
    filter(higherGeography == nm, !is.na(baseline)) %>%
    transmute(species = scientificName, phylum, class,
              depth = case_when(habitat == "Shallow" ~ "S", habitat == "Not shallow" ~ "NS", TRUE ~ "NA"),
              limit = r2(sp_limit), current = r2(baseline), ssp1 = r2(ssp126_dec100),
              ssp2 = r2(ssp245_dec100), ssp3 = r2(ssp370_dec100), group, iucn = category)
  sst <- climate_sites %>% filter(higherGeography == nm)
  sst_out <- if (nrow(sst) > 0) list(current = r2(sst$baseline_depthsurf_mean[1]),
    ssp1 = r2(sst$ssp126_depthsurf_dec100_mean[1]), ssp2 = r2(sst$ssp245_depthsurf_dec100_mean[1]),
    ssp3 = r2(sst$ssp370_depthsurf_dec100_mean[1])) else NULL
  hist <- climate_hist %>%
    filter(parent_area_name == nm, year < 2024) %>%
    group_by(station, year) %>%
    summarise(temp = round(mean(depth_surface), 3), .groups = "drop") %>%
    filter(!is.na(temp))
  hist_out <- lapply(split(hist, hist$station), function(h) list(year = h$year, temp = h$temp))
  write_out(list(species = cs, sst = sst_out, history = hist_out), file.path("sites", slug, "climate.json"))
}

message("Done: ", normalizePath(out))
