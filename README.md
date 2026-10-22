# rk.ipumsr

![Version](https://img.shields.io/badge/Version-0.0.2-blue.svg)
[![License: GPL v3](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)
![RKWard](https://img.shields.io/badge/Platform-RKWard-green)
[![R Linter](https://github.com/AlfCano/rk.ipumsr/actions/workflows/lintr.yml/badge.svg)](https://github.com/AlfCano/rk.ipumsr/actions/workflows/lintr.yml)
![AI Gemini](https://img.shields.io/badge/AI-Gemini-4285F4?logo=googlegemini&logoColor=white)

**An RKWard GUI Plugin for IPUMS API Integration and Multi-Year Survey Data Processing**

`rk.ipumsr` provides a seamless, point-and-click graphical interface inside RKWard to automatically fetch, pool, and label survey data from the **IPUMS Current Population Survey (CPS)** using the official `ipumsr` API. It eliminates the need to manually navigate the IPUMS website, download `.dat` files, or write complex extraction code.

This package includes tools for multi-year data pooling, automatic label conversion, native RKWard metadata injection, and specialized survey weight adjustments.

---

## 🌟 Key Features

* **Zero-Code IPUMS Extracts:** Define your variables, select your years, and let the plugin ping the IPUMS servers to download and parse the microdata directly into your RKWard workspace.
* **Smart Sample Selection:** Easily toggle between **March ASEC** (for Poverty and Annual Income analysis) and **Basic Monthly ORG** (for Hourly Wages and Union analysis). The plugin automatically requests the correct weights (`ASECWT` vs `WTFINL` / `EARNWT`).
* **Automated Data Pooling:** Select a Start and End year; the plugin will automatically request a harmonized, pooled dataset for the entire period.
* **Native Metadata Integration:** Automatically converts IPUMS value labels into R factors and injects `.rk.meta` attributes so column descriptions (e.g., "Birthplace") appear natively in the RKWard Data Viewer.
* **Pooled Weight Adjustments:** A dedicated utility to safely divide survey weights by the number of years in your pooled dataset, preventing artificial population inflation in your analysis.
* **Multilingual:** Fully translated into English, Spanish, French, German, and Portuguese (Brazil).

---

## What's New in Version 0.0.2

*   **Enhanced API Key Management:** Added a dedicated checkbox to explicitly overwrite an existing IPUMS API key stored in the `.Renviron` file. This makes it much easier to update or replace your credentials without leaving the RKWard GUI or manually editing system files.
*   **Improved Credential Safety:** The plugin now safely checks before overwriting API keys, passing the `overwrite = TRUE` argument only when explicitly requested by the user.
*   **Under-the-Hood Stability:** Fixed a bug related to plugin regeneration (the `rkwarddev` "File already exists" error) by implementing a pre-clean routine, ensuring smoother updates for developers modifying the plugin.

---

## ⚙️ Prerequisites

You must have [RKWard](https://rkward.kde.org/) installed along with the following R packages:

```R
install.packages(c("ipumsr", "dplyr"))
```

**⚠️ IPUMS API Key Required:**
To use this plugin, you must have a registered account at [cps.ipums.org](https://cps.ipums.org/) and generate an API Key. You can paste this key directly into the plugin interface or store it permanently in your `.Renviron` file.

---

## 🚀 Installation

You can install this plugin directly from GitHub using `devtools`:

```R
# Install the plugin
devtools::install_github("AlfCano/rk.ipumsr")
```

Once installed, open RKWard, navigate to **Settings -> Configure RKWard -> Plugins**, and activate `rk.ipumsr`.

---

## 🛠️ Usage Workflow

This plugin adds two new tools to your RKWard menus, neatly categorized under the **Data** tab:

### 1. Download IPUMS CPS Data
**Navigate to:** `Data` ➔ `Official Statistics` ➔ `IPUMS` ➔ `Download IPUMS CPS`

* **Setup & Years:** Paste your API key (if not globally saved), select your Start and End years, and choose whether you need the ASEC Supplement or the Basic Monthly ORG.
* **Variables:** Check the boxes to include Base Demographics, Migration data, or Economic indicators. You can also type specific IPUMS variable codes (e.g., `OCC`, `IND`) in the Extra Variables matrix.
* **Output:** Choose to convert labels to factors and apply RKWard GUI metadata. Name your output object and click Submit. *Note: Fetching data from IPUMS servers may take a couple of minutes depending on the server load.*

### 2. Adjust Pooled Weights
**Navigate to:** `Data` ➔ `Official Statistics` ➔ `IPUMS` ➔ `Adjust Pooled Weights`

* **Data & Variables:** Select your freshly downloaded pooled dataset, identify the `YEAR` column, and select the survey weight you plan to use (e.g., `EARNWT`).
* **Output:** The plugin calculates the number of distinct years in the dataset and creates a new, annualized weight variable (e.g., `WEIGHT_POOLED`) natively in your Global Environment.

---

## 🧪 The Testing Workflow

Follow this step-by-step guide to test the API connection and the weight adjustment tool.

1.  **Open `Data > Official Statistics > IPUMS > Download IPUMS CPS`**
    *   *IPUMS API Key:* Paste your personal API key here.
    *   *Start Year:* `2023` | *End Year:* `2025`
    *   *Sample Type:* Basic Monthly ORG
    *   *Variables Tab:* Leave the default checkboxes enabled. In the "Extra Variables" matrix, type `EARNWT`.
    *   *Output Tab:* Keep defaults and set name to `cps_data_extract`. Click **Submit**.
    *   *Wait for the console to confirm the download is complete.*
2.  **Verify Metadata in RKWard:**
    *   Go to your Workspace panel and double click `cps_data_extract`.
    *   Verify that the column headers display full descriptions (e.g., "Age", "Sex") instead of just raw variable names, confirming the `.rk.meta` injection worked.
3.  **Open `Data > Official Statistics > IPUMS > Adjust Pooled Weights`**
    *   *Data.frame:* Select `cps_data_extract`
    *   *YEAR variable:* Select `YEAR`
    *   *Weight variable:* Select `EARNWT`
    *   *New weight variable:* Type `WEIGHT_POOLED`. Click **Submit**.
4.  **Verify the Adjustment:**
    *   Check your dataset again. You should see a new column called `WEIGHT_POOLED` where every value is exactly one-third ($1/3$) of the original `EARNWT` value.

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
