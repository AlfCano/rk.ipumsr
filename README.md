# rk.ipumsr

![Version](https://img.shields.io/badge/Version-0.2.0-blue.svg)
[![License: GPL v3](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)
![RKWard](https://img.shields.io/badge/Platform-RKWard-green)
[![R Linter](https://github.com/AlfCano/rk.ipumsr/actions/workflows/lintr.yml/badge.svg)](https://github.com/AlfCano/rk.ipumsr/actions/workflows/lintr.yml)
![AI Gemini](https://img.shields.io/badge/AI-Gemini-4285F4?logo=googlegemini&logoColor=white)

**An RKWard GUI Plugin for Full IPUMS API Integration, Multi-Year Survey Processing, and Aggregate/GIS Data**

`rk.ipumsr` provides a seamless, point-and-click graphical interface inside RKWard to browse metadata, submit extracts, monitor job status, and import data across **all 11 IPUMS API-supported collections** using the official `ipumsr` package. It eliminates the need to manually navigate IPUMS web portals, download `.dat`/`.zip` files, or write boilerplate extraction code.

This package covers microdata pooling, aggregate census tables and shapefiles (`sf`), extract history recovery, automatic label conversion, native RKWard metadata injection, and survey weight adjustments.


> **Current Scope & Ecosystem Integration:** `rk.ipumsr` supports API-driven extracts across all **9 IPUMS microdata collections** (`usa`, `cps`, `ipumsi`, `atus`, `ahtus`, `mtus`, `nhis`, `meps`, `dhs`) and **2 aggregate/GIS collections** (`nhgis`, `ihgis`). For local DDI XML/DAT microdata files (or collections without API support such as PMA, MICS, or Higher Ed), see the companion plugin [`rk.ddi.import`](https://github.com/AlfCano/rk.ddi.import). Part of the [`rk.universe`](https://alfcano.github.io/rk.universe/) teaching suite, its outputs feed directly into `rk.survey.design`, `rk.gtsummary`, `rk.storytelling.survey`, `rk.rnaturalearth`, and `rk.map.localities`.

---

## 🌟 Key Features

* **Complete IPUMS API Coverage (11 Collections):**
  * **Microdata (`define_extract_micro`):** Dedicated dialogs for **IPUMS CPS** (ASEC & Basic Monthly ORG), **IPUMS USA (ACS)** (1-Year & 5-Year), **IPUMS International** (`ipumsi`), **IPUMS Time Use** (`atus`, `ahtus`, `mtus` with `time_use_variables` and ATUS-only `sample_members`), **IPUMS Health Surveys** (`nhis`, `meps` with MEPS-only `rectangular_on`), and **IPUMS DHS** (`dhs`).
  * **Aggregate & GIS (`define_extract_agg`):** Compact 5-tab interface for **IPUMS NHGIS** (Datasets, Time Series Tables, Shapefiles, Geographic Extents) and **IPUMS IHGIS** (International Census Tables), with automatic CSV/shapefile separation, `file_select` support, and optional `sf` auto-join by `GISJOIN`.
* **Built-in Catalog & Metadata Browsers:**
  * **Browse IPUMS Samples:** Live lookup of `get_sample_info()` across all 9 microdata collections with text filtering.
  * **Browse Aggregate Metadata:** Inspect NHGIS/IHGIS catalogs (`datasets`, `data_tables`, `time_series_tables`, `shapefiles`, `tabulation_geographies`) or inspect tables and geographic levels for a specific dataset (`get_metadata()`).
* **Extract History & Re-download:** View recent extracts across any collection (including extracts created on the IPUMS website), verify download availability (`72h` microdata / `14d` NHGIS), resume in-progress extracts, or automatically resubmit expired definitions.
* **Resilient Network Polling:** All downloaders use fault-tolerant `tryCatch()` polling with `get_extract_info()` and automatic download retries to survive transient network timeouts without losing submitted extracts.
* **Native Metadata & Pooled Weights:** Automatically converts IPUMS value labels into R factors, injects `.rk.meta` attributes for the RKWard Data Viewer, and provides an Auto-Focus **Adjust Pooled Weights** utility (`PERWT`, `ASECWT`, `EARNWT`).
* **Multilingual:** Fully translated into English, Spanish, French, German, and Portuguese (Brazil).

---

## What's New in Version 0.2.0

*   **100% IPUMS API Coverage (8 New Components):**
    *   Added microdata downloaders for **IPUMS International (`ipumsi`)**, **IPUMS Time Use (`atus`/`ahtus`/`mtus`)**, **IPUMS Health Surveys (`nhis`/`meps`)**, and **IPUMS DHS (`dhs`)** powered by a shared internal JS builder.
    *   Added **Browse IPUMS Samples** (`get_sample_info`) to search sample IDs directly inside RKWard.
    *   Added **Download IPUMS Aggregate / GIS** (`nhgis` & `ihgis`) with a compact 5-tab layout, case-sensitive matrix parsing, multi-CSV `file_select`, and optional `sf` auto-join by `GISJOIN`.
    *   Added **Browse Aggregate Metadata** (`get_metadata_catalog` & `get_metadata`) to inspect tables and geographic levels before downloading.
    *   Added **Extract History & Re-download** (`get_extract_history` & `get_extract_info`) to check past extracts, resume waiting, re-download active files, or auto-resubmit expired extracts.
*   **Resilient Polling & Download Retries:** Replaced bare `wait_for_extract()` calls with `tryCatch()` status polling and download retries across CPS, USA, microdata, aggregate, and history components so temporary `curl` timeouts no longer abort long extracts.
*   **Updated Translations:** Added full i18n coverage (Spanish, French, German, Portuguese-BR) for all new dialogs and options.

## What's New in Version 0.1.0

*   **Added IPUMS USA (ACS) Support:** Introduced `Download IPUMS USA (ACS)` supporting **ACS 1-Year (`usYYYYa`)** and **ACS 5-Year (`usYYYYc`)** samples (`2014+`), with migration/language/qualification presets (`SPEAKENG`, `DEGFIELD`, `YRSUSA1`, `MET2023`, `OCC2010`, `WKSWORK2`, `INCWAGE`) and automatic *End Year* locking for 5-Year samples.
*   **Auto-Focus Variable Selector & Matrix Sanitization:** Upgraded `Adjust Pooled Weights` with XML `<connect>` auto-focus and sanitized extra variable matrices against blank rows.

## What's New in Version 0.0.2

*   **Enhanced API Key Management:** Added a dedicated checkbox to overwrite an existing IPUMS API key in `.Renviron` (`overwrite = TRUE`) and improved `rkwarddev` regeneration stability.

---

## ⚙️ Prerequisites

You must have [RKWard](https://rkward.kde.org/) installed along with the following R packages:

```R
install.packages(c("ipumsr", "dplyr", "haven"))
```

*(Optional)* For reading or auto-joining **IPUMS NHGIS shapefiles**, install `sf`:

```R
install.packages("sf")
```

**⚠️ IPUMS API Key & Per-Collection Registration Required:**
* You need an IPUMS API Key stored in `.Renviron` or pasted into the dialog.
* While a single IPUMS account and API Key work across all collections, **IPUMS requires one-time registration approval on each collection's website** before the API allows extracts from it (e.g., `cps.ipums.org`, `usa.ipums.org`, `international.ipums.org`, `nhgis.org`, etc.). Note that **IPUMS DHS** also requires country-level data access approval through [The DHS Program](https://dhsprogram.com/).

**🌐 Network Troubleshooting (10s Timeout / IPv6):**
If your institutional network or ISP causes `curl` to time out connecting to `api.ipums.org:443` after 10 seconds, run this in the RKWard R Console (or add it to `~/.Rprofile`) to force IPv4 and increase the connection timeout:

```R
httr::set_config(httr::config(ipresolve = 1, connecttimeout = 30))
```

---

## 🚀 Installation

### Option 1: From R-Universe (Recommended)
Run the following in the RKWard R Console:

```R
install.packages(
  "rk.ipumsr",
  repos = c("https://alfcano.r-universe.dev", "https://cloud.r-project.org")
)
```

### Option 2: From GitHub

```R
# install.packages("remotes")
remotes::install_github("AlfCano/rk.ipumsr")
```
Restart RKWard to load the new menu entries. If the menu does not appear automatically, enable `rk.ipumsr` under **Settings -> Configure RKWard -> Plugins**.

---

## 🛠️ Usage Workflow

This plugin adds **11 tools** under `Data` ➔ `Official Statistics` ➔ `IPUMS`:

### A. Microdata Downloaders (6 tools)
1. **Download IPUMS CPS:** March ASEC & Basic Monthly ORG (`cpsYYYY_03s` / `cpsYYYY_03b`), multi-year pooling, automatic `ASECWT` vs `WTFINL`.
2. **Download IPUMS USA (ACS):** 1-Year (`usYYYYa`) or 5-Year (`usYYYYc`), automatic `PERWT` & `HHWT`, migration/qualification presets. *(Each 1-year ACS file contains ~3.3M rows).*
3. **Download IPUMS International:** Global census and labor force extracts (`ipumsi`) using sample IDs from *Browse IPUMS Samples* (e.g., `mx2020a`, `co2018a`).
4. **Download IPUMS Time Use:** Supports `atus`, `ahtus`, and `mtus`, with `time_use_variables` matrix and ATUS-only `sample_members` options.
5. **Download IPUMS Health Surveys:** Supports `nhis` (`ihYYYY`) and `meps` (`mpYYYY`) with MEPS-only `rectangular_on` (`P`, `R`, `A`, `I`).
6. **Download IPUMS DHS:** Demographic and Health Surveys (`dhs`) using single-unit-of-analysis sample IDs from *Browse IPUMS Samples*.

### B. Aggregate & GIS Downloader (1 tool)
7. **Download IPUMS Aggregate / GIS:** Supports `nhgis` (`geog_levels`, Time Series Tables, Shapefiles, Geographic Extents, optional `sf` join by `GISJOIN`) and `ihgis` (`tabulation_geographies`) in a compact 5-tab interface.

### C. Browsers, History & Weight Utilities (4 tools)
8. **Browse IPUMS Samples:** Searches `get_sample_info()` across all 9 microdata collections with optional text filtering.
9. **Browse Aggregate Metadata:** Queries `get_metadata_catalog()` or `get_metadata()` (tables + geographic levels) for `nhgis` and `ihgis`.
10. **Extract History & Re-download:** Lists recent extracts (`get_extract_history()`), downloads active extracts by number, resumes queued/started runs, or automatically resubmits expired definitions.
11. **Adjust Pooled Weights:** Auto-Focus utility that divides pooled weights (`PERWT`, `ASECWT`, `EARNWT`) by the number of distinct `YEAR` values.

---

## 🗺️ Spatial Ecosystem Integration (`rk.rnaturalearth` & `rk.map.localities`)

* **Country / State Choropleths (`ACS`, `CPS`, `ipumsi`, `ihgis`, `dhs`):** Summarize your IPUMS dataset by country or state/province (`Admin 0` / `Admin 1`) and join/plot it using **`rk.rnaturalearth`** (`Download -> Process -> Plot`).
* **Non-US Municipal / District Choropleths (`ipumsi`, `ihgis`):** Since the IPUMS API does not provide shapefiles for International or IHGIS data, download `Admin Level 2` boundaries with **`rk.map.localities`** (GeoBoundaries) and merge carefully (watching for homonymous municipality names across states).
* **US County / Tract Choropleths (`NHGIS`):** Use `Download IPUMS Aggregate / GIS` with **Shapefile Names + Auto-join by `GISJOIN`** to get an `sf` object directly, then style it in the **Plot** module of `rk.rnaturalearth` or `rk.map.localities`.

---

## 🧪 The Testing Workflow

### Option A: Testing IPUMS CPS + Pooled Weights (2023–2025)
1.  **Open `Data > Official Statistics > IPUMS > Download IPUMS CPS`**
    *   *Start Year:* `2023` | *End Year:* `2025` | *Sample Type:* **March ASEC**
    *   *Extra Variables:* `ASECWT` | *Save Data as:* `cps_data_extract`. Click **Submit**.
2.  **Open `Data > Official Statistics > IPUMS > Adjust Pooled Weights`**
    *   *Data.frame:* `cps_data_extract` | *YEAR:* `YEAR` | *Weight:* `ASECWT` | *New weight:* `WEIGHT_POOLED`.
    *   Verify every value in `WEIGHT_POOLED` equals $1/3$ of `ASECWT`.

### Option B: Testing IPUMS USA (ACS)
1.  **Open `Data > Official Statistics > IPUMS > Download IPUMS USA (ACS)`**
    *   Toggle *ACS Sample Type* to **5-Year (`usYYYYc`)** and verify *End Year* disables automatically; switch back to **1-Year (`usYYYYa`)** (`2023`–`2023`).
    *   Optionally add `BPLD` and `EDUCD` in *Extra Variables* and click **Submit**.

### Option C: Testing Aggregate Metadata, NHGIS & History
1.  **Open `Browse Aggregate Metadata`:** Select `nhgis`, Mode = *Inspect Dataset Details*, Dataset = `1990_STF1`. Confirm tables (`NP1`, `NP2`, ...) and geographic levels (`nation`, `state`, ...) render in Output.
2.  **Open `Download IPUMS Aggregate / GIS`:** Set Dataset = `1990_STF1`, Table = `NP1`, Geog Level = `state`, uncheck *Save Spatial Data* (unless adding a shapefile), and click **Submit**.
3.  **Open `Extract History & Re-download`:** Select `nhgis`, Mode = *Browse Recent Extract History* to see your extract numbered and marked `downloadable = TRUE`, then test *Download / Resume Extract by Number* with that extract number.

---

## 🌍 Internationalization (i18n)

The graphical interface automatically adapts to your RKWard language settings. Currently supported languages:
* 🇺🇸 English (Default)
* 🇪🇸 Spanish (Español)
* 🇫🇷 French (Français)
* 🇩🇪 German (Deutsch)
* 🇧🇷 Portuguese (Português do Brasil)

---

## 📝 License and Author

**Author:** Alfonso Cano ([@AlfCano](https://github.com/AlfCano))  
**Email:** alfonso.cano@correo.buap.mx  
*   **Assisted by:** Gemini, a large language model from Google.
*   **License:** GPL (>= 3)

This project is licensed under the **GPL (>= 3)** License.
