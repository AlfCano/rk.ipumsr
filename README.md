# rk.ipumsr

![Version](https://img.shields.io/badge/Version-0.1.0-blue.svg)
[![License: GPL v3](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)
![RKWard](https://img.shields.io/badge/Platform-RKWard-green)
[![R Linter](https://github.com/AlfCano/rk.ipumsr/actions/workflows/lintr.yml/badge.svg)](https://github.com/AlfCano/rk.ipumsr/actions/workflows/lintr.yml)
![AI Gemini](https://img.shields.io/badge/AI-Gemini-4285F4?logo=googlegemini&logoColor=white)

**An RKWard GUI Plugin for IPUMS API Integration and Multi-Year Survey Data Processing**

`rk.ipumsr` provides a seamless, point-and-click graphical interface inside RKWard to automatically fetch, pool, and label survey and census microdata from **IPUMS Current Population Survey (CPS)** and **IPUMS USA (American Community Survey - ACS)** using the official `ipumsr` API. It eliminates the need to manually navigate the IPUMS website, download `.dat` files, or write complex extraction code.

This package includes tools for multi-year data pooling, automatic label conversion, native RKWard metadata injection, and specialized survey weight adjustments.


> **Current Scope & Ecosystem Integration:** `rk.ipumsr` supports API-driven extracts from **IPUMS CPS** (March ASEC and Basic Monthly ORG) and **IPUMS USA** (ACS 1-Year and 5-Year samples, 2014 onward). For local DDI XML/DAT microdata files from other collections (such as IPUMS International), see the companion plugin [`rk.ddi.import`](https://github.com/AlfCano/rk.ddi.import). Both are part of the [`rk.universe`](https://alfcano.github.io/rk.universe/) teaching suite and feed directly into `rk.survey.design`, `rk.gtsummary`, and `rk.storytelling.survey`.

---

## 🌟 Key Features

* **Zero-Code IPUMS Extracts (CPS & USA):** Define your variables, select your years, and let the plugin ping the IPUMS servers to download and parse the microdata directly into your RKWard workspace.
* **Smart Sample & Weight Selection:**
  * **IPUMS CPS:** Toggle between **March ASEC** (Poverty and Annual Income) and **Basic Monthly ORG** (Hourly Wages and Union analysis), automatically requesting `ASECWT` vs `WTFINL`.
  * **IPUMS USA (ACS):** Toggle between **ACS 1-Year (`usYYYYa`)** and **ACS 5-Year (`usYYYYc`)**, automatically requesting `PERWT` and `HHWT`, with built-in UI guardrails that disable *End Year* for 5-year samples to prevent overlapping windows.
* **Migration & Qualification Presets:** Dedicated ACS checkboxes for labor and migration research (`BPL`, `CITIZEN`, `YRIMMIG`, `YRSUSA1`, `SPEAKENG`, `EDUC`, `DEGFIELD`, `OCC2010`, `MET2023`, `UHRSWORK`, `WKSWORK2`, `INCWAGE`).
* **Automated Data Pooling:** Select a Start and End year; the plugin automatically requests a harmonized, pooled dataset across multiple years (CPS or 1-Year ACS).
* **Native Metadata Integration:** Automatically converts IPUMS value labels into R factors and injects `.rk.meta` attributes so column descriptions (e.g., "Birthplace") appear natively in the RKWard Data Viewer.
* **Pooled Weight Adjustments (with Auto-Focus):** A dedicated utility that automatically filters columns from the selected `data.frame` and safely divides survey weights (`PERWT`, `ASECWT`, `EARNWT`) by the number of years in your pooled dataset, preventing artificial population inflation.
* **Multilingual:** Fully translated into English, Spanish, French, German, and Portuguese (Brazil).

---

## What's New in Version 0.1.0

*   **Added IPUMS USA (ACS) Support:** Introduced a dedicated `Download IPUMS USA (ACS)` plugin component supporting both **ACS 1-Year (`usYYYYa`)** and **ACS 5-Year (`usYYYYc`)** samples from 2014 onward.
*   **ACS Migration, Language & Labor Presets:** Included quick-select groups featuring `SPEAKENG`, `DEGFIELD`, `YRSUSA1`, `MET2023`, `OCC2010`, `UHRSWORK`, `WKSWORK2`, and `INCWAGE`.
*   **Smart UI Logic & Matrix Sanitization:** Added dynamic XML logic to disable *End Year* when *ACS 5-Year* is selected (preventing overlapping multi-year downloads) and sanitized the *Extra Variables* matrix in JavaScript to ignore blank rows and whitespace.
*   **Auto-Focus Variable Selector:** Upgraded `Adjust Pooled Weights` with XML `<connect>` auto-focus so the variable selector immediately displays only columns belonging to the selected `data.frame`, alongside updated guidance for `PERWT`.
*   **Updated Translations & Dependencies:** Expanded i18n `.po`/`.mo` translations across all five supported languages and formally added `haven` to package dependencies.

## What's New in Version 0.0.2

*   **Enhanced API Key Management:** Added a dedicated checkbox to explicitly overwrite an existing IPUMS API key stored in the `.Renviron` file. This makes it much easier to update or replace your credentials without leaving the RKWard GUI or manually editing system files.
*   **Improved Credential Safety:** The plugin now safely checks before overwriting API keys, passing the `overwrite = TRUE` argument only when explicitly requested by the user.
*   **Under-the-Hood Stability:** Fixed a bug related to plugin regeneration (the `rkwarddev` "File already exists" error) by implementing a pre-clean routine, ensuring smoother updates for developers modifying the plugin.

---

## ⚙️ Prerequisites

You must have [RKWard](https://rkward.kde.org/) installed along with the following R packages:

```R
install.packages(c("ipumsr", "dplyr", "haven"))
```

**⚠️ IPUMS API Key & Collection Access Required:**
To use this plugin, you must have a registered IPUMS account and generate an API Key. While a single API key works across IPUMS collections, make sure you have activated access for the specific collection you intend to download at [cps.ipums.org](https://cps.ipums.org/) and/or [usa.ipums.org](https://usa.ipums.org/). You can paste this key directly into the plugin interface or store it permanently in your `.Renviron` file.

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

You can install this plugin directly from GitHub using `remotes`:

```R
# install.packages("remotes")
remotes::install_github("AlfCano/rk.ipumsr")
```
Restart RKWard to load the new menu entries. If the menu does not appear automatically, enable `rk.ipumsr` under **Settings -> Configure RKWard -> Plugins**.

---

## 🛠️ Usage Workflow

This plugin adds **three** tools to your RKWard menus, neatly categorized under the **Data** tab:

### 1. Download IPUMS CPS Data
**Navigate to:** `Data` ➔ `Official Statistics` ➔ `IPUMS` ➔ `Download IPUMS CPS`

* **Setup & Years:** Paste your API key (if not globally saved), select your Start and End years, and choose whether you need the March ASEC Supplement or the Basic Monthly ORG.
* **Variables:** Check the boxes to include Base Demographics, Migration data, or Economic indicators. You can also type specific IPUMS variable codes (e.g., `OCC`, `IND`) in the Extra Variables matrix.
* **Output:** Choose to convert labels to factors and apply RKWard GUI metadata. Name your output object (`cps_asec_data` by default) and click Submit.

### 2. Download IPUMS USA (ACS)
**Navigate to:** `Data` ➔ `Official Statistics` ➔ `IPUMS` ➔ `Download IPUMS USA (ACS)`

* **Setup & Years:** Paste your API key (if not globally saved), select `ACS 1-Year Sample (usYYYYa)` for a single year or multi-year range, or `ACS 5-Year Sample (usYYYYc)` (uses *Start Year* only). *Warning: Each 1-year ACS file contains ~3.3M rows; pooling multiple ACS years requires substantial RAM.*
* **Variables:** Toggle presets for Base Demographics (including `MET2023`), Migration & Language (`YRSUSA1`, `SPEAKENG`), and Qualification & Labor (`DEGFIELD`, `OCC2010`, `WKSWORK2`, `INCWAGE`). Add extra variables such as `BPLD`, `OCCSOC`, `INDNAICS`, or `WKSWORK1` (for 2019+) in the matrix.
* **Output:** Configure factor conversion and metadata injection, name your workspace object (`usa_acs_data` by default), and click Submit.

### 3. Adjust Pooled Weights
**Navigate to:** `Data` ➔ `Official Statistics` ➔ `IPUMS` ➔ `Adjust Pooled Weights`

* **Data & Variables:** Select your freshly downloaded pooled dataset (CPS or 1-Year ACS); the variable selector automatically filters to show only columns from that dataset. Identify the `YEAR` column and select the survey weight you plan to use (e.g., `PERWT`, `ASECWT`, or `EARNWT`).
* **Output:** The plugin calculates the number of distinct years in the dataset and creates a new, annualized weight variable (e.g., `WEIGHT_POOLED`) natively in your Global Environment.

---

## 🧪 The Testing Workflow

### Option A: Testing IPUMS CPS + Pooled Weights (2023–2025)
1.  **Open `Data > Official Statistics > IPUMS > Download IPUMS CPS`**
    *   *IPUMS API Key:* Paste your personal API key here (or leave blank if already stored in `.Renviron`).
    *   *Start Year:* `2023` | *End Year:* `2025`
    *   *Sample Type:* **March ASEC** *(1 annual sample per year)*
    *   *Variables Tab:* Leave the default checkboxes enabled. In the "Extra Variables" matrix, type `ASECWT`.
    *   *Output Tab:* Keep defaults and set name to `cps_data_extract`. Click **Submit**.
    *   *Wait for the console to confirm the extract download and parsing are complete.*
2.  **Verify Metadata in RKWard:**
    *   Go to your Workspace panel and double-click `cps_data_extract`.
    *   Verify that the column headers display full descriptions (e.g., "Age", "Sex") instead of just raw variable names, confirming `.rk.meta` injection worked.
3.  **Open `Data > Official Statistics > IPUMS > Adjust Pooled Weights`**
    *   *Data.frame:* Select `cps_data_extract` (verify the left selector auto-focuses on its columns).
    *   *YEAR variable:* Select `YEAR`
    *   *Weight variable:* Select `ASECWT`
    *   *New weight variable:* Type `WEIGHT_POOLED`. Click **Submit**.
4.  **Verify the Adjustment:**
    *   Inspect `cps_data_extract`: you will see a new column `WEIGHT_POOLED` where every value equals exactly one-third ($1/3$) of the original `ASECWT` value.

### Option B: Testing IPUMS USA (ACS)
1.  **Open `Data > Official Statistics > IPUMS > Download IPUMS USA (ACS)`**
    *   Toggle *ACS Sample Type* to **ACS 5-Year Sample (`usYYYYc`)** and confirm *End Year* disables automatically; switch back to **ACS 1-Year Sample (`usYYYYa`)**.
    *   *Start Year:* `2023` | *End Year:* `2023`
    *   *Variables Tab:* Keep defaults and optionally add `BPLD` and `OCCSOC` in *Extra Variables* (leaving an extra blank row tests automatic whitespace/blank sanitization).
    *   *Output Tab:* Keep `usa_acs_data` and click **Submit**.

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
