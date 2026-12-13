# Global_Climateflation_IMFER_AE

This repository contains the replication package for "The Global Effects of Climateflation" by Erik Andres-Escayola, published in IMF Economic Review, 2026. It reproduces the main Figures of the paper: Figure 3, Figure 4, Figure 6, Figure 8.

## Disclaimer & Terms of Use

This replication package—including all code, scripts, and accompanying datasets—is provided strictly for academic, educational, and non-commercial research purposes. You may reproduce, modify, and use these materials to verify the findings of the associated study or to conduct further non-commercial scholarly work, provided that appropriate credit is given to the original author.

Any remaining errors are the author's own.

Copyright (c) 2026 Erik Andres-Escayola. All rights reserved.

---

## Repository structure

```text
Global_Climateflation_IMFER_AE/
├── README.md                                  # this file
├── main_R.R                                   # entry point (R)      -> Figures 3a, 3b, 4
├── main_Matlab.m                              # entry point (MATLAB) -> Figures 6, 8
│
├── data/                                      # input data
│   ├── data_macro_wide_global.xlsx            # global aggregate sample (wide)
│   ├── data_macro_long_panel.csv              # multi-country panel sample (long)
│   ├── data_macro_long_spillover.csv          # country spillover sample (long)
│   ├── data_macro_wide_spillover_extensions.xlsx  # country spillover sample, extensions
│   ├── iso_mapping.csv                        # country / ISO2 / ISO3 / region mapping
│   └── lagorder_lp_country_individual.csv     # country-specific lag order for the local projections
│
├── subroutines/                               # estimation and plotting routines
│   ├── libraries.R                            # package loading + sourcing of functions/
│   ├── local_proj_global.R                    # local projections using global aggregates -> Figure 3a
│   ├── local_proj_panel.R                     # panel local projections using panel -> Figure 3b
│   ├── local_proj_spillover.R                 # local projections using spillover -> Figure 4
│   ├── plot_irf_bands.R                       # IRF plot with confidence bands
│   ├── plot_irf_bands_countries.R             # IRF plot with confidence bands and grid across variables
│   ├── local_proj_spillover_sign.m            # sign-dependent (asymmetric) local projections -> Figure 6
│   └── local_proj_spillover_stratification.m  # state-dependent (stratified) local projections -> Figure 8
│
├── functions/                                 # user-defined helper functions
│   ├── compute_irf.R                          # LP estimator, panel
│   ├── compute_irf_indiv.R                    # LP estimator, country-individual
│   ├── scale_output.R                         # rescaling of IRF output, panel
│   ├── scale_output_indiv.R                   # rescaling of IRF output, country-individual
│   ├── plot_variables.R                       # plots of data before and after transformations
│   ├── generate_chart.R                       # chart builder
│   ├── lp_sign.m                              # LP estimator with sign asymmetry
│   └── lp_stratification.m                    # LP estimator with state stratification
│
└── Results/                                   # output: figures (.png) and IRF tables (.xlsx)
    ├── Figure3a/                              # global commodity-price responses
    ├── Figure3b/                              # panel commodity-price responses
    ├── Figure4/                               # spillover responses
    │   ├── agri/                              # agricultural commodity group
    │   └── food/                              # food commodity group
    ├── Figure6/                               # sign-dependent responses
    │   ├── agri/
    │   └── food/
    └── Figure8/                               # state-dependent responses
        ├── agri/
        └── food/
```

---

## Software requirements

**R** — `R version used = 4.6.1`.  
`subroutines/libraries.R` installs any missing packages automatically.

**MATLAB** — `MATLAB version used = R2026a`.  
`main_Matlab.m` resolves its own paths from the location of the open editor file and adds `functions/`, `subroutines/`, `data/` and `Results/` to the path.

---

## How to reproduce the results

### 1. R pipeline — Figures 3a, 3b and 4

1. Open `main_R.R`.
2. Set the working directory at the top of the script to the local path of this repository:

   ```r
   WD <- "<PATH/TO>/Global_Climateflation_IMFER_AE/"   # adapt to your local path
   ```

3. Run the script. It loops over the three model configurations (`global`, `panel`, `spillover`), sourcing the corresponding routine in `subroutines/` and then its plotting script, and writes figures and IRF tables into the matching `Results/` subfolder.

Approximate runtime: `20 minutes`.

### 2. MATLAB pipeline — Figures 6 and 8

1. Open `main_Matlab.m` in the MATLAB editor (paths are derived from the open file, so run it from the editor rather than via `run` from another folder).
2. Run the script. It loads `data/data_macro_wide_spillover_extensions.xlsx`, loops over the two commodity groups (`_agri`, `_food`), and calls the sign and stratification routines, writing output into `Results/Figure6/` and `Results/Figure8/`.

Approximate runtime: `5 minutes`.

---

## Figure-to-script map

| Paper figure | Entry point | Routine | Output folder |
| :--- | :--- | :--- | :--- |
| Figure 3a | `main_R.R` | `subroutines/local_proj_global.R` + `plot_irf_bands.R` | `Results/Figure3a/` |
| Figure 3b | `main_R.R` | `subroutines/local_proj_panel.R` + `plot_irf_bands.R` | `Results/Figure3b/` |
| Figure 4 | `main_R.R` | `subroutines/local_proj_spillover.R` + `plot_irf_bands_countries.R` | `Results/Figure4/` |
| Figure 6 | `main_Matlab.m` | `subroutines/local_proj_spillover_sign.m` (`functions/lp_sign.m`) | `Results/Figure6/` |
| Figure 8 | `main_Matlab.m` | `subroutines/local_proj_spillover_stratification.m` (`functions/lp_stratification.m`) | `Results/Figure8/` |

---

## Data

| File | Used by | Contents |
| :--- | :--- | :--- |
| `data_macro_wide_global.xlsx` | `local_proj_global.R` | Global aggregate sample, wide format |
| `data_macro_long_panel.csv` | `local_proj_panel.R` | Country panel sample, long format |
| `data_macro_long_spillover.csv` | `local_proj_spillover.R` | Spillover sample, long format |
| `data_macro_wide_spillover_extensions.xlsx` | `main_Matlab.m` | Spillover sample with extension variables, wide format |
| `iso_mapping.csv` | `local_proj_panel.R`, `local_proj_spillover.R` | Country names, ISO2/ISO3 codes, region, central bank |
| `lagorder_lp_country_individual.csv` | `local_proj_spillover.R` | Country- and variable-specific lag orders |

The `source` field in the long files groups series as `ctot_data_ctot` (commodity terms of trade), `era5wb_data_ctot` (climate variables) and `controls_data_ctot` (macro controls).