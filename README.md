# Corridor Failure and Targeted Attack in the Global Submarine Cable Network: Evidence from the Red Sea, Taiwan and Tonga

COSC 421 (Network Science) final project, University of British Columbia Okanagan.

Team: Sultan Aldeiro, Su Myat Thwe, John Kwon

## About

We build a country-level network from 608 in-service submarine cables (185 countries and territories) and compare two kinds of failure on it:

- **Targeted failure:** remove the highest-betweenness country, recalculate, and repeat.
- **Corridor failure:** remove every cable that crosses one area (Red Sea, near Taiwan, near Tonga).

## Research questions

1. Which countries have the highest degree and betweenness, and how does the average degree compare to that of a random network?
2. How much of the network remains connected under targeted failure and under corridor failure?
3. Which countries lose access in more than one scenario, or rely on one or two cables?
4. Does our Red Sea scenario correspond to the countries affected by the 2024 cuts?
5. Which new cable connection keeps the most vulnerable countries connected?

## Main findings

- Removing 20 high-betweenness countries leaves 41.1% of countries in the giant component. Removing the highest-degree countries leaves 84.9%, and random removal 87.0%.
- The Red Sea corridor leaves 94.6% connected but cuts off seven countries, four of which have four or more cables. Random loss of the same number of links cuts off 0.16 such countries on average.
- The Red Sea scenario matched three of the eight countries reported affected in 2024.
- The best single new cable keeps two more countries connected.

## Folder layout

```
R/                    analysis scripts, run in numbered order
data/manual/          hand-made list of countries reported affected in 2024
data/processed/       cleaned tables
data/raw/             downloaded files (not committed)
results/              output tables (csv)
figures/              plots
reports/overleaf/     final report (LaTeX, Springer LNCS)
reports/              mid-project report
presentation/         presentation slides
docs/data_notes.md    data source and cleaning decisions
```

## How to run

Requires R. `R/00_setup.R` installs any missing packages (including `igraph`, `sf`, `ggplot2` and `dplyr`).

1. Open `C421_Project.Rproj` in RStudio.
2. Run `source("R/run_all.R")`.

The first script downloads a fresh copy of the TeleGeography data, which may differ from our snapshot. To keep our cleaned snapshot in `data/processed/`, skip the download and cleaning steps:

```r
skip_scripts <- c("01_download_data.R", "02_clean_data.R")
source("R/run_all.R")
```

The corridor script also needs the cable route file `data/raw/cable_geo.json`, which is not committed. See `docs/data_notes.md`.

## Report

To build the PDF, upload the contents of `reports/overleaf/` to Overleaf and compile `main.tex`.

## Data

Cable and landing point data are from the [TeleGeography Submarine Cable Map](https://www.submarinecablemap.com), downloaded in November 2026.
