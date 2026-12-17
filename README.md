# PublicTransportDataQuality

How good is Great Britain's public transport timetable data, and is it being
converted correctly? This repo compares the timetable sources with each other
(TNDS TransXChange, BODS TransXChange, the DfT's BODS GTFS and bustimes.org)
and checks the conversions against operators' own published timetables and
against the raw TransXChange files.

It was split out of
[PublicTransportAnalysis](https://github.com/PlaceBasedCarbonCalculator/PublicTransportAnalysis)
on 30 November 2026. That repo produces the LSOA public transport frequency
series for [Carbon & Place](https://www.carbon.place); this one asks whether
the data under it is right. The files here were copied from
PublicTransportAnalysis at commit `955fb37`. Their full history up to the
split is in that repo (tag `pre-split-2026-11-30`).

## How it relates to PublicTransportAnalysis

- **Both repos must be checked out side by side**
  (`../PublicTransportAnalysis`). The shared conversion and counting code is
  not copied. `_targets.R` sources `R/config.R`, `R/convert.R`,
  `R/frequency.R`, `R/zones.R` and `R/coverage.R` from the sibling repo, then
  this repo's own `R/`. A change to those files there can invalidate targets
  here, which is intended: it is the same code.
- **The published-series feeds are converted there, not here.** The source
  comparison's TNDS column (the October 2022–2026 snapshots) and a few
  scripts read feeds the sibling pipeline builds.
  [scripts/stage_series_feeds.R](scripts/stage_series_feeds.R) hard-links them
  into `gtfs/`. The links take no extra disk space and keep the `gtfs/...`
  paths that the shared `resolve_feed_path()` requires. `_targets.R` declares
  them as file targets with the same names they have there (`tnds_20221102` …
  `tnds_20261002`). **Re-run the staging script after the sibling repo
  reconverts a year**, or this repo keeps comparing against the old feed.
- Everything this repo converts itself goes to its own `gtfs/` and
  `gtfs/cache/`. That covers the July and November 2026 TNDS snapshots and
  their edition variants, BODS TransXChange 2022–2026 and November 2026, the
  BODS coach snapshot of 18 November, and the combined feeds.
- `.Rprofile` stops UK2GTFS from re-downloading its packaged data on load,
  which under parallel conversion can silently downgrade it (see the comments
  in that file). Keep it.

## Running

```r
# in this directory, with ../PublicTransportAnalysis checked out
# (R >= 4.3, dev UK2GTFS installed)
source("scripts/stage_series_feeds.R")   # after any series reconversion there
targets::tar_make()                      # or: Rscript run.R
```

## Input data

Nothing is read from anyone's own drive. The pipeline's inputs are:

- **`localdata/`**: the raw timetable downloads, about 31 GB. These are the
  TNDS snapshots, the BODS TransXChange archives, the DfT's BODS GTFS feeds
  and the BODS coach feed. The folder keeps the layout of the shared raw
  archive (SCRAPE_dft `data/Archive/raw`: `TNDS/`, `BODS/TransXchange/`,
  `BODS/GTFS/`, `BODS/Coach/`), with one `YYYY-MM-DD` folder per snapshot. It is not committed:
  only [localdata/MANIFEST.csv](localdata/MANIFEST.csv) (every file and its
  size) and [localdata/README.md](localdata/README.md) are. Fill it with
  `Rscript scripts/stage_localdata.R [source_root]`, which copies and checks
  every file in the manifest and can be re-run to resume or verify a copy.
  `.Rprofile` points the shared `load_cfg()$data_root` here by setting
  `UK2GTFS_DATA`. This affects this repo only; the sibling repo keeps its
  own data root.
- **`input/`**: the plain LSOA21/DZ22 zone polygons
  (`GB_LSOA_2021_22_plain.Rds`), cached from the PlaceBasedCarbonCalculator
  build. They are not committed. A collaborator without `../build` needs a
  copy of the file placed in `input/`.
- **`gtfs/tnds_20XX_merged.zip`**: the published-series feeds, converted by
  the sibling repo and hard-linked in by `scripts/stage_series_feeds.R`.
- **Live downloads made by targets**: NaPTAN, the National Operator Codes and
  the bank-holiday calendar. These have `cue = never`, so a refresh happens
  only when you invalidate them on purpose.
- **Fixed inputs committed under `data/`**: the published timetables, the
  bustimes.org scrapes and the stop-location scans.

Snapshot ids stay compact (`"20261118"`) in target, cache and output names.
`raw_dir()` in [R/raw_data.R](R/raw_data.R) maps a source and snapshot id to
its raw folder (`snapshot_folder()` in the sibling's `R/config.R` gives the
`YYYY-MM-DD` name). The sibling repo still reads an older layout of the same
archive (`TransXChange/`, `OpenBusData/`), so the two conversions that read
raw folders directly, TNDS and BODS TransXChange, are repeated there as
`convert_tnds_snapshot_raw()` and `convert_bods_txc_raw()`. Keep them in step
with the sibling's `convert_tnds_snapshot()` and `convert_bods_txc()`.

## Reports

- [reports/bus_source_comparison.md](reports/bus_source_comparison.md) — a
  three-way comparison of the bus timetable sources (TNDS, BODS
  TransXChange, BODS GTFS), one snapshot per year for 2022–2026.
- [reports/source_triangulation.md](reports/source_triangulation.md) — all
  three sources at once rather than in pairs, and the test of whether
  converting TNDS and BODS TransXChange **together** would beat the DfT's
  GTFS. It would not: the merge adds 0.5% to the national mean, and for
  filling zones where TNDS has no service the DfT's GTFS is strictly better
  (7 blank zones against 33). Also settles why BODS TransXChange is thin —
  London and Scotland are 86% of it, and the English residue is particular
  operators, not noise — and finds that the two archives hold *identical*
  timetables for about seven routes in ten. Turns up two further things: a
  run count is not like-for-like against an operator publishing *dated*
  vehicle journeys rather than recurring patterns (Brighton & Hove, which a
  run count undercounts ninefold), and a UK2GTFS defect the overlap patch
  did not cover, **now fixed**: rule 1 of `txc_filter_files()` deduplicated on
  operator + ServiceCode + StartDate + line with the operating day set absent
  from the key *and* from the metadata it read, so a publisher filing one
  document per day type lost all but one. It hit TNDS as well as BODS.
  Reconverting on the fix raises BODS TransXChange 18% at zone level, halves
  its distance to the DfT's feed, and repairs Manchester Metrolink from 476
  journeys a day to 1,463 against the DfT's independent 1,432 — TNDS had been
  carrying a third of Manchester's tram service. TNDS bus moves 0.08%, no
  route group loses runs, and deduplication removes exactly the same 32,895
  TNDS duplicates as before, so nothing was double-counted back in. Along the
  way it settles something that governs every UK2GTFS change: **a package fix
  cannot reach a converted feed on its own.** `post_convert()` applies
  `patch_naptan()` before the conversion cache is written and
  `convert_txc_cached()` skips conversion when the cache exists, so the
  package version is baked into each cache and never revisited — reinstalling
  and re-running reuses everything and changes nothing. That is also what
  moved 178 stops between the two 2026 builds (165 of them repairs, and not
  the filter, which cannot see a coordinate the TransXChange files never
  state), so a before-and-after measures the age of the cache as much as the
  change under test. Standalone, not a pipeline target:
  `scripts/source_triangulation.R`, `scripts/source_forward_horizon.R`,
  `scripts/txc_archive_index.py`, `scripts/txc_compare_same_route.py`,
  `scripts/txc_extract_operator.py`,
  `scripts/bods_operator_filter_check.R`,
  `scripts/bods_daytype_filter_check.R`,
  `scripts/stop_move_attribution.R`.
- [reports/pdf_validation.md](reports/pdf_validation.md) — the sources checked
  against operators' own published timetables, which is the only evidence that
  says which of them is *right* rather than only that they differ.
- [reports/lsoa_disagreement.md](reports/lsoa_disagreement.md) — where TNDS
  and BODS GTFS disagree most, zone by zone, the routes responsible, and
  **which of the two sources is wrong** where the evidence decides it: the gap
  split into journeys against operating days, weighed against each source's
  residual duplication and daily profile. Covers every mode, where the largest
  non-bus disagreement turns out to be classification rather than missing
  service — the DLR, the Glasgow Subway and the heritage railways are each
  carried by both sources under different modes.
- [reports/source_disagreement_investigation.md](reports/source_disagreement_investigation.md)
  — the LSOA disagreements traced back into the raw TransXChange. Why
  duplicates survive `gtfs_deduplicate()` (`arrival_time` is in the journey
  signature, worth 0.137% of a feed); why TNDS services stop mid-window (they
  genuinely do — TNDS has no forward horizon, and every published year from
  2021 loses 3–10% of its service across its own counting window); and why
  services go missing (a `ServiceCode` collision in `txc_filter_files()` that
  deletes 3.4% of the South East, including five whole Crawley routes). Also
  finds the DfT's own GTFS carrying Birmingham route 74 twice over on every
  weekday. Reproduced by `scripts/source_disagreement/`.
- [reports/near_duplicate_journeys.md](reports/near_duplicate_journeys.md) —
  the duplication deduplication cannot see: one service registered twice from
  two working timetables a minute apart. How common it is, what tolerance
  would catch it, and why that tolerance is not safe as a default.

Later reports, in the order the work was done:

- [reports/route_279_pdf_validation.md](reports/route_279_pdf_validation.md)
  and [reports/route_validation_69_A1_142.md](reports/route_validation_69_A1_142.md)
  — the largest single-route disagreements checked against operators' running
  schedules.
- [reports/zone_pdf_validation_refresh.md](reports/zone_pdf_validation_refresh.md)
  — whether the October 2026 fixes improved the zone checks.
- [reports/tnds_conversion_investigation.md](reports/tnds_conversion_investigation.md)
  — why TNDS is wrong where it is: the raw TransXChange behind the July 2026
  snapshot. Section 3 is the evidence behind the series' 14-day window.
- [reports/missing_timetables.md](reports/missing_timetables.md) — the
  documents the zone check needed and could not collect automatically.
- [reports/stop_disagreement.md](reports/stop_disagreement.md) — TNDS against
  the DfT's BODS GTFS, stop by stop.
- [reports/tnds_conversion_audit_stops.md](reports/tnds_conversion_audit_stops.md)
  — where TNDS misses the timetable at the case stops: conversion or data?
- [reports/TNDS_vs_BODS_report.md](reports/TNDS_vs_BODS_report.md) — where
  the differences between TNDS, BODS TransXChange and BODS GTFS come from, and
  how to reconcile them.
- [reports/gtfs_iteration_nov2026.md](reports/gtfs_iteration_nov2026.md) —
  towards a definitive GTFS: errors found, fixed and still open.
- [reports/route_subset_audit.md](reports/route_subset_audit.md) — which
  TransXChange files should be converted, tested on a subset of routes.
- [reports/stop_disagreement_cities.md](reports/stop_disagreement_cities.md)
  and [reports/stop_disagreement_cities_1120.md](reports/stop_disagreement_cities_1120.md)
  — London and the West Midlands stop by stop, with bustimes.org as referee
  (19 and 20 November 2026; the second covers bus and coach and three TNDS
  editions).
- [reports/stop_location_quality.md](reports/stop_location_quality.md) — stop
  positions in TNDS, BODS and NaPTAN.
- [reports/filtering_rules_overview.md](reports/filtering_rules_overview.md)
  — every rule between a published timetable and the trips counted, and the
  case that made each one necessary.

The audits of the published series itself stay in
[PublicTransportAnalysis](https://github.com/PlaceBasedCarbonCalculator/PublicTransportAnalysis),
where a reconversion re-runs them: non-bus modes, archive coverage, the
Friends of the Earth comparison and metro duplicate copies.

## Conversions performed here

- **BODS TransXChange 2022–2026** — one change archive per comparison year,
  converted for the source-comparison report. Each archive holds every
  revision of every dataset, so superseded revisions are dropped with
  `txc_filter_files()`/`filter_duplicate_files`, keeping the revision valid on
  that year's analysis date.
- **Combined TNDS + BODS TransXChange, November 2026 (validation only)** —
  `build_combined_feed()` in `R/convert_combined.R`. It matches services
  across the two converted, already filtered feeds, takes each one from a
  single source, and writes the result with and without the cross-file copy
  rule (`gtfs/combined_<snapshot>[_xcopy]_merged.zip`; the choice for every
  service is in `data/combined/<snapshot>/`). It is built for 18 November
  (scored against bustimes.org in `reports/stop_disagreement_cities_1120.md`)
  and 11 November (scored against operators' timetables,
  `stop_pdf_nov_combined`). It is not used by the yearly series.
- **TNDS July and November 2026**, and the 18 November snapshot in three
  editions (2.5, 2.1 and the blend of the two; `R/convert_editions.R`) with
  `naptan_fill` stop locations.

These use the same conversion functions and post-treatment as the series
(the sibling's `R/convert.R`), plus `R/convert_editions.R` and
`R/convert_copies.R` (the cross-file copy rule).

The July 2026 TNDS snapshot (`tnds_20260726`) is kept because every published
timetable in `data/example_timetables/` was collected for the July window and
the zone-level checks were measured over it. That makes it the snapshot the
validation reports are re-measured on after a conversion fix. The November
snapshots (11 and 18 November) match the documents collected in October and
November and the bustimes.org scrapes.

**Plain zones.** The comparison and zone-gap analyses use the plain LSOA21 /
DZ22 boundaries (`input/GB_LSOA_2021_22_plain.Rds`, from the sibling's
`ensure_plain_zones()`), not the widened zones the series counts with.
Widening makes zones overlap, so one stop falls in several and a
disagreement between two sources at that stop would be counted several times
over. Unmodified boundaries tile the country, so each difference is counted
once. Both versions cover the same 43,064 areas with the same codes.

## Repo layout

```
_targets.R               pipeline definition (sources the sibling's shared R/)
run.R                    convenience wrapper for targets::tar_make()
R/comparison.R           three-source bus comparison, 2022-2026
R/convert_combined.R     TNDS + BODS TransXChange, one source chosen per service
R/convert_copies.R       cross-file copy rule and the filtering-rules report
R/convert_editions.R     TNDS editions and naptan_fill stop locations
R/raw_data.R             raw folder layout; TNDS and BODS TXC conversions
R/route_match.R          matching a service across sources by number and stops
R/lsoa_gap.R             zone-level TNDS vs BODS GTFS disagreement and verdicts
R/stop_gap.R             stop-level disagreement
R/stop_city.R            city comparisons against bustimes.org
R/stop_locations.R       stop position quality
R/pdf_timetable.R        reading journey times out of published timetables
R/pdf_validation.R       checking each source against those timetables
R/stop_pdf_validation.R  the same at the case stops
R/near_duplicates.R      the duplication exact matching cannot see
reports/                 reports (Rmd sources + rendered md + figures)
scripts/                 standalone analyses, scrapers and audits
data/                    analysis outputs, published timetables, scrapes
gtfs/                    GTFS converted here + hard links to the series (ignored)
localdata/               raw input data (ignored; manifest + README committed)
input/                   plain zone polygons (ignored)
backups/, logs/          pre-rebuild backups and run logs (ignored)
```
