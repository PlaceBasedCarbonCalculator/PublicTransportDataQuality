# Where the raw timetable downloads live, and the two conversions that read
# them directly.
#
# The data root (cfg$data_root, set to localdata/ by .Rprofile) follows the
# layout of the shared raw archive, SCRAPE_dft/data/Archive/raw:
#
#   TNDS/<YYYY-MM-DD>/                    TNDS regional zips (+ TNDSV2.5/)
#   BODS/TransXchange/<YYYY-MM-DD>/       BODS change archive
#   BODS/GTFS/<YYYY-MM-DD>/               the DfT's BODS GTFS
#   BODS/Coach/<YYYY-MM-DD>/              BODS coach TransXChange
#
# ../PublicTransportAnalysis reads an older layout of the same archive
# (TransXChange/, OpenBusData/...) and its convert_tnds_snapshot() and
# convert_bods_txc() build those paths internally. So the two are repeated
# here with the paths taken from raw_dir(); everything below them - the
# edition choice, the cached per-region conversion, the trim and the write -
# is still the sibling's shared code.

#' Raw folder for one source and snapshot, under the data root
#'
#' @param source "tnds", "bods_txc", "bods_gtfs" or "bods_coach"
#' @param snapshot compact snapshot id ("20261118") or NULL for the source's
#'   top folder
raw_dir <- function(source, snapshot = NULL, cfg = load_cfg()) {
  sub <- switch(source,
                tnds = "TNDS",
                bods_txc = "BODS/TransXchange",
                bods_gtfs = "BODS/GTFS",
                bods_coach = "BODS/Coach",
                stop("unknown raw source: ", source))
  d <- file.path(cfg$data_root, sub)
  if (is.null(snapshot)) d else file.path(d, snapshot_folder(snapshot))
}

#' The sibling's convert_tnds_snapshot(), reading raw_dir("tnds", snapshot)
#'
#' Same edition choice, caches (gtfs/cache/tnds_<snapshot>[_v25]/) and output
#' (gtfs/tnds_<snapshot>_merged.zip); only the source folder differs.
convert_tnds_snapshot_raw <- function(snapshot, cal, naptan, cfg = load_cfg()) {
  src <- raw_dir("tnds", snapshot, cfg)
  ed <- tnds_edition(src)
  message("TNDS ", snapshot, ": TransXChange ", ed$version, " edition, ",
          length(ed$zips), " archive(s)")
  zips <- ed$zips
  if (length(zips) == 0) stop("No TNDS zips found in ", src)
  if (!any(grepl("NCSD", zips))) {
    message("Note: no NCSD.zip (coach) in TNDS snapshot ", snapshot)
  }

  snap_date <- lubridate::ymd(snapshot)
  gtfs_all <- lapply(zips, function(z) {
    region <- gsub("\\.zip$", "", basename(z))
    cache <- file.path(cfg$gtfs_dir, "cache",
                       paste0("tnds_", snapshot, ed$cache_suffix),
                       paste0(region, ".zip"))
    convert_txc_cached(z, cache, cal, naptan,
                       scotland = ifelse(region == "S", "yes", "no"),
                       cfg = cfg,
                       trim = c(snap_date - tnds_trim_days(),
                                snap_date + tnds_trim_days()),
                       filter_duplicate_files = TRUE,
                       filter_date = snap_date)
  })

  merged <- UK2GTFS::gtfs_merge(gtfs_all, force = TRUE)
  merged <- UK2GTFS::gtfs_clean(merged)
  write_repo_gtfs(merged, paste0("tnds_", snapshot, "_merged"))
}

#' The sibling's convert_bods_txc(), reading raw_dir("bods_txc", snapshot)
#'
#' Same cache (gtfs/cache/bods_txc_<snapshot>_full.zip) and output
#' (gtfs/bods_txc_<snapshot>.zip); only the source folder differs.
convert_bods_txc_raw <- function(snapshot, cal, naptan, archive, filter_date,
                                 cfg = load_cfg()) {
  src <- file.path(raw_dir("bods_txc", snapshot, cfg), archive)

  cache <- file.path(cfg$gtfs_dir, "cache",
                     paste0("bods_txc_", snapshot, "_full.zip"))
  if (!file.exists(cache)) {
    gtfs <- UK2GTFS::transxchange2gtfs(src, silent = TRUE, cal = cal,
                                       naptan = naptan,
                                       ncores = cfg$ncores,
                                       try_mode = TRUE, force_merge = TRUE,
                                       filter_duplicate_files = TRUE,
                                       filter_date = as.Date(filter_date))
    gtfs <- post_convert(gtfs, cfg$ncores)
    dir.create(dirname(cache), showWarnings = FALSE, recursive = TRUE)
    write_repo_gtfs(gtfs, gsub("\\.zip$", "", basename(cache)),
                    dirname(cache))
    rm(gtfs)
  }
  # Read back so trimming sees gtfs_read() column classes
  gtfs <- UK2GTFS::gtfs_read(cache)
  snap_date <- lubridate::ymd(snapshot)
  gtfs <- UK2GTFS::gtfs_trim_dates(gtfs, startdate = snap_date - 31,
                                   enddate = snap_date + 31)
  write_repo_gtfs(gtfs, paste0("bods_txc_", snapshot))
}
