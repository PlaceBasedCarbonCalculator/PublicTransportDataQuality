# Rename dated snapshot folders under root/ or root/<type>/ to YYYY-MM-DD.
# Only directories at those two levels are touched; files and
# folder contents are never renamed. Invalid dates and clashes are skipped.
root    <- "D:/OneDrive - University of Leeds/Data/UK2GTFS/TransXChange"
dry_run <- TRUE   # TRUE = print planned renames only

to_iso <- function(x) {
  d <- NA
  if (grepl("^\\d{4}-\\d{2}-\\d{2}$", x)) return(NA)              # already standard
  if (grepl("^\\D*\\d{8}$", x)) {                                  # YYYYMMDD, dat_YYYYMMDD, data_...
    d <- as.Date(sub("^\\D*", "", x), "%Y%m%d")
  } else if (grepl("^\\D*\\d{2}-\\d{2}-\\d{2}$", x)) {             # YY-MM-DD
    d <- as.Date(sub("^\\D*", "", x), "%y-%m-%d")
  } else if (grepl("^\\D*\\d{4}[-_.]\\d{2}[-_.]\\d{2}$", x)) {     # YYYY_MM_DD, prefixed YYYY-MM-DD
    d <- as.Date(gsub("[_.]", "-", sub("^\\D*", "", x)), "%Y-%m-%d")
  } else {
    return(NA)                                                     # not a date folder
  }
  if (is.na(d)) { message("SKIP invalid date: ", x); return(NA) }
  format(d, "%Y-%m-%d")
}

# Dated folders may sit in root itself (RailDataPortal/<date>) or one level
# down (OpenBusData/<type>/<date>). Deeper level first, so parent paths stay valid.
parents <- c(list.dirs(root, recursive = FALSE), root)
for (t in parents) {
  for (old in list.dirs(t, full.names = FALSE, recursive = FALSE)) {
    new <- to_iso(old)
    if (is.na(new) || new == old) next
    from <- file.path(t, old); to <- file.path(t, new)
    if (dir.exists(to)) { message("SKIP target exists: ", to); next }
    message(basename(t), ": ", old, " -> ", new)
    if (!dry_run && !file.rename(from, to)) message("FAILED: ", from)
  }
}
