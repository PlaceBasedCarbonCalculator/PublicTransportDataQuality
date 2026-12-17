# localdata/

This folder holds the raw timetable downloads that the pipeline and the
scripts read: about 31 GB. Only this README and `MANIFEST.csv` are committed;
the data files themselves are git-ignored.

## Filling it

```sh
Rscript scripts/stage_localdata.R [source_root]
```

Run this from the repository root. `source_root` is the shared raw timetable
archive, `data/Archive/raw` in the SCRAPE_dft SharePoint library, laid out
like this folder. It defaults to that library as synced by OneDrive
(`D:/OneDrive - University of Leeds/SCRAPE_dft - Documents/data/Archive/raw`).
If your sync is somewhere else, pass that path instead.

The script:

- copies every file listed in `MANIFEST.csv`;
- skips files already present at the right size;
- exits with an error listing anything missing or the wrong size.

Re-run it to resume an interrupted copy, or to check a copy you received
some other way, such as a shared drive or a disk.

`.Rprofile` sets `UK2GTFS_DATA` to this folder, which makes it the data root
for every R session started in the repo. The Python scanners in `scripts/`
also default to it.

## Contents

Each snapshot sits in a `YYYY-MM-DD` folder named after its download date.
`used_by` in the manifest says whether the targets pipeline needs a file
(`pipeline`) or only the standalone scripts do (`scripts`).

| Folder | Source | Snapshots |
|---|---|---|
| `TNDS/<date>/` | [TNDS](https://www.travelinedata.org.uk/): regional TransXChange 2.1 zips, plus the 2.5 edition in `TNDSV2.5/` | 2026-07-26, 2026-10-02 (scripts), 2026-11-11, 2026-11-18 |
| `BODS/TransXchange/<date>/` | [BODS](https://data.bus-data.dft.gov.uk/) timetable change archive (`bodds_archive_*.zip`) | 2022-11-02, 2023-11-01, 2024-10-07, 2025-10-06, 2026-10-03, 2026-11-11, 2026-11-18 |
| `BODS/GTFS/<date>/` | The DfT's national BODS GTFS (`itm_all_gtfs.zip`) | 2022-11-02, 2023-11-01, 2024-10-07, 2025-10-06, 2026-02-04 (scripts), 2026-07-26, 2026-10-03, 2026-11-11, 2026-11-18 |
| `BODS/Coach/<date>/` | BODS coach timetables (`TxC-2.4.zip`) | 2026-11-18 |

These are historical downloads. Neither TNDS nor BODS republishes a past
snapshot, so the only way to reproduce one is to copy it from someone who
already has it.

Some inputs are kept elsewhere: the zone polygons in `input/`, the
published-series feeds that come from `../PublicTransportAnalysis`, and the
live NaPTAN and NOC downloads. See "Input data" in the top-level README.
