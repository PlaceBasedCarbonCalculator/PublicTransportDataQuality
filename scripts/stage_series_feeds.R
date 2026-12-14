# Stage the published-series feeds from ../PublicTransportAnalysis into gtfs/.
#
# This repo compares sources against the published TNDS series (the
# comparison's TNDS column, scripts/source_disagreement/, stop_move_attribution)
# but does not convert it: those feeds are built by the sibling
# PublicTransportAnalysis pipeline. They are hard-linked into gtfs/ rather
# than read in place because resolve_feed_path() (sibling R/config.R) prefixes
# the data root to any path not starting with "gtfs/", and widening it would
# invalidate every counting target there. A hard link costs no disk space and
# keeps the literal "gtfs/..." paths the code uses.
#
# Re-run this after PublicTransportAnalysis reconverts a series year: a
# rebuilt feed is a new file, so the old link would keep pointing at the old
# content. targets then sees the stub file targets in _targets.R change and
# re-runs what depends on them, exactly as it did in the single repo.
#
# Run from the repo root:
#   "C:\Program Files\R\R-4.3.3\bin\Rscript.exe" scripts/stage_series_feeds.R

pta <- "../PublicTransportAnalysis"
stopifnot(dir.exists(file.path(pta, "gtfs")))

# Series feeds this repo reads, PTA -> here.
series_files <- c(sprintf("tnds_%s_merged.zip",
                          c("20180515", "20191008", "20200701", "20211012",
                            "20221102", "20231101", "20241004", "20251003",
                            "20261002", "20260204")))
# Series per-file caches this repo reads (directories: junctions, not links).
series_dirs <- c("cache/tnds_20261002_v25")

# Feeds converted here that a historic PTA script still reads, here -> PTA
# (scripts/metro_duplicates/verify_fixes.R).
reverse_files <- c("tnds_20260726_merged.zip")

link_file <- function(from, to) {
  if (!file.exists(from)) { message("missing, skipped: ", from); return(invisible(FALSE)) }
  if (file.exists(to)) {
    same <- tools::md5sum(from) == tools::md5sum(to)
    if (isTRUE(unname(same)) && file.info(from)$mtime == file.info(to)$mtime) return(invisible(TRUE))
    unlink(to)
  }
  dir.create(dirname(to), recursive = TRUE, showWarnings = FALSE)
  ok <- file.link(from, to)
  if (!ok) stop("could not hard-link ", from, " -> ", to,
                " (both repos must be on the same NTFS volume)")
  message("linked ", to)
  invisible(ok)
}

link_dir <- function(from, to) {
  if (!dir.exists(from)) { message("missing, skipped: ", from); return(invisible(FALSE)) }
  if (dir.exists(to)) return(invisible(TRUE))
  dir.create(dirname(to), recursive = TRUE, showWarnings = FALSE)
  if (.Platform$OS.type == "windows") {
    ok <- Sys.junction(normalizePath(from), to)
  } else {
    ok <- file.symlink(normalizePath(from), to)
  }
  if (!ok) stop("could not link directory ", from, " -> ", to)
  message("linked dir ", to)
  invisible(ok)
}

for (f in series_files) link_file(file.path(pta, "gtfs", f), file.path("gtfs", f))
for (d in series_dirs)  link_dir(file.path(pta, "gtfs", d), file.path("gtfs", d))
for (f in reverse_files) link_file(file.path("gtfs", f), file.path(pta, "gtfs", f))
