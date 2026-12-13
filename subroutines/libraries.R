
# load libraries
# ==============================================================================

# main packages
Sys.setenv(TZ = "Europe/Brussels")
Sys.getenv("TZ")

packages <- c(
  "dplyr", "tidyr", "lubridate", "ggplot2", "readxl", "readr", "openxlsx",
  "vars", "lpirfs", "seasonal", "plm", "pglm", "lmtest", "boot", "zoo",
  "ROCR", "pROC", "PRROC", "logistf", "tictoc", "haven",
  "ggpubr", "reshape2", "grid", "gridExtra"
)

# install only missing packages
missing_pkgs <- packages[!packages %in% installed.packages()[, "Package"]]
if (length(missing_pkgs) > 0) {
  install.packages(missing_pkgs, dependencies = TRUE)
}
invisible(lapply(packages, library, character.only = TRUE))  # load packages


# import user-defined functions
source(paste0(WD,"functions/plot_variables.R"))
source(paste0(WD,"functions/compute_irf.R"))
source(paste0(WD,"functions/scale_output.R"))
source(paste0(WD,"functions/compute_irf_indiv.R"))
source(paste0(WD,"functions/scale_output_indiv.R"))
source(paste0(WD,"functions/generate_chart.R"))