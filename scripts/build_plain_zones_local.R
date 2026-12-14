# Build plain GB zone polygons (input/GB_LSOA_2021_22_plain.Rds, EPSG:27700)
# from open ONS LSOA21 (England & Wales) and Scottish Government DZ22
# boundary files when ../build/_targets/objects/bounds_lsoa_GB_full is not
# available locally.
#
# Output schema matches ../PublicTransportAnalysis/R/zones.R (43,064 areas:
# 35,672 E&W LSOA21 + 7,392 Scottish DZ22, columns LSOA21CD + geometry).
#
# Usage:
#   EW_LSOA21_PATH=/path/to/LSOA_2021_EW_BGC.geojson \
#   SC_DZ22_PATH=/path/to/SG_DataZoneBdry_2022.gpkg \
#   Rscript scripts/build_plain_zones_local.R
# or:
#   Rscript scripts/build_plain_zones_local.R <ew_lsoa21_path> <sc_dz22_path>

args <- commandArgs(trailingOnly = TRUE)
ew_path <- if (length(args) >= 1L && nzchar(args[1L])) {
  args[1L]
} else {
  Sys.getenv("EW_LSOA21_PATH", unset = "")
}
sc_path <- if (length(args) >= 2L && nzchar(args[2L])) {
  args[2L]
} else {
  Sys.getenv("SC_DZ22_PATH", unset = "")
}
out_path <- "input/GB_LSOA_2021_22_plain.Rds"

if (!nzchar(ew_path) || !nzchar(sc_path)) {
  stop(
    "Provide England/Wales LSOA21 and Scotland DZ22 boundary paths via ",
    "positional args (`Rscript scripts/build_plain_zones_local.R <ew> <sc>`) ",
    "or EW_LSOA21_PATH / SC_DZ22_PATH environment variables.",
    call. = FALSE
  )
}
if (!file.exists(ew_path)) stop("E&W LSOA21 file not found: ", ew_path)
if (!file.exists(sc_path)) stop("Scotland DZ22 file not found: ", sc_path)

pick_col <- function(df, candidates, label) {
  hit <- intersect(candidates, names(df))
  if (length(hit) == 0L) {
    stop("None of [", paste(candidates, collapse = ", "), "] found in ", label)
  }
  hit[1L]
}

message("Reading E&W LSOA21 boundaries: ", ew_path)
ew <- sf::st_read(ew_path, quiet = TRUE)
ew_col <- pick_col(ew, c("LSOA21CD", "lsoa21cd"), "E&W LSOA21")
ew <- ew[, ew_col]
names(ew)[1L] <- "LSOA21CD"
ew <- sf::st_transform(ew, 27700)
sf::st_geometry(ew) <- "geometry"
ew <- sf::st_cast(ew, "MULTIPOLYGON")

message("Reading Scotland DZ22 boundaries: ", sc_path)
sc <- sf::st_read(sc_path, quiet = TRUE)
sc_col <- pick_col(sc, c("dzcode", "DZCode", "DataZone", "LSOA21CD"), "Scotland DZ22")
sc <- sc[, sc_col]
names(sc)[1L] <- "LSOA21CD"
sc <- sf::st_transform(sc, 27700)
sf::st_geometry(sc) <- "geometry"
sc <- sf::st_cast(sc, "MULTIPOLYGON")

zones <- rbind(ew, sc)
zones$LSOA21CD <- as.character(zones$LSOA21CD)
zones <- zones[order(zones$LSOA21CD), ]
rownames(zones) <- NULL

invalid <- which(!sf::st_is_valid(zones))
if (length(invalid) > 0L) {
  message("Repairing ", length(invalid), " invalid geometries with st_make_valid()")
  zones$geometry[invalid] <- sf::st_make_valid(zones$geometry[invalid])
}

stopifnot(
  nrow(zones) == 43064L,
  identical(names(zones)[1L], "LSOA21CD"),
  identical(sf::st_crs(zones)$epsg, 27700L),
  !anyNA(zones$LSOA21CD),
  length(unique(zones$LSOA21CD)) == 43064L
)

dir.create(dirname(out_path), showWarnings = FALSE, recursive = TRUE)
saveRDS(zones, out_path)
message(
  "Wrote ", out_path, " (", nrow(zones), " zones, EPSG:",
  sf::st_crs(zones)$epsg, ")"
)
