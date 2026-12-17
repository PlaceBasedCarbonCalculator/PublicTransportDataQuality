# Copy the raw input data this repo needs into localdata/.
#
#   Rscript scripts/stage_localdata.R [source_root]
#
# source_root is the shared raw timetable archive, laid out with YYYY-MM-DD
# snapshot folders (TNDS/<date>/, BODS/GTFS/<date>/, BODS/TransXchange/<date>/,
# ...). It defaults to the SCRAPE_dft SharePoint library as synced by OneDrive,
# data/Archive/raw; pass your own sync path if yours differs.
#
# Every file listed in localdata/MANIFEST.csv is copied to the same relative
# path under localdata/. A file already there at the manifest's size is
# skipped, so the script can be re-run to resume an interrupted copy or to
# check a copy obtained some other way. Nothing outside localdata/ is written.
#
# Run from the repository root. Exits with status 1 if anything is missing or
# the wrong size afterwards.

args <- commandArgs(trailingOnly = TRUE)
src_root <- if (length(args) >= 1) args[1] else
  "D:/OneDrive - University of Leeds/SCRAPE_dft - Documents/data/Archive/raw"
dest_root <- "localdata"

man <- utils::read.csv(file.path(dest_root, "MANIFEST.csv"),
                       colClasses = "character")
man$bytes <- as.numeric(man$bytes)

ok_size <- function(path, bytes) file.exists(path) & file.size(path) == bytes

dest <- file.path(dest_root, man$path)
todo <- which(!ok_size(dest, man$bytes))
message(nrow(man) - length(todo), " of ", nrow(man), " files already present; ",
        "copying ", length(todo), " (",
        round(sum(man$bytes[todo]) / 1e9, 1), " GB) from ", src_root)

for (i in todo) {
  from <- file.path(src_root, man$path[i])
  if (!file.exists(from)) {
    message("MISSING at source: ", man$path[i])
    next
  }
  dir.create(dirname(dest[i]), showWarnings = FALSE, recursive = TRUE)
  message(sprintf("[%d/%d] %s (%.2f GB)", match(i, todo), length(todo),
                  man$path[i], man$bytes[i] / 1e9))
  # Copy to a temporary name and rename, so an interrupted copy never leaves
  # a truncated file under the real name.
  tmp <- paste0(dest[i], ".part")
  if (!file.copy(from, tmp, overwrite = TRUE, copy.date = TRUE) ||
      !file.rename(tmp, dest[i])) {
    message("FAILED: ", man$path[i])
    unlink(tmp)
  }
}

bad <- man$path[!ok_size(dest, man$bytes)]
if (length(bad)) {
  message(length(bad), " file(s) missing or the wrong size:\n  ",
          paste(bad, collapse = "\n  "))
  quit(status = 1)
}
message("localdata complete: ", nrow(man), " files, ",
        round(sum(man$bytes) / 1e9, 1), " GB")
