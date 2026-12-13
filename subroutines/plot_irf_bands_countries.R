
# plot IRF results in grid
# ==============================================================================

library(dplyr)
library(tidyr)
library(readxl)
library(ggplot2)
library(forcats)
library(purrr)
library(RColorBrewer)

## define folder path  and specs
cmd_list <- c("agri", "food")

for (cmdtype in cmd_list) {

data_plot <- list()
endog_var <- "ctot"
shock_var <- "tas"
bracketname <- ""
suffixname <- "LP_spillover"
horizonback <- 0

folder_in <- paste0("Results/",folder, cmdtype,"/")
folder_res <- paste0("Results/", folder)
file_paths <- list.files(path = folder_in, pattern = "\\.xlsx$", full.names = TRUE)


if (cmdtype == "agri"){
  fig_name <- "Figure4a"
} else if (cmdtype == "food") {
  fig_name <- "Figure4b"
}

cmd_variant <- paste0("comm_",cmdtype)

var_order <- c(
  cmd_variant,
  "mpi",
  "ppi_expect",
  "ppi_intermed",
  "ppi_inv",
  "ppi_cons",
  "ppi_manuf",
  "ppi_tot",
  "hcpi_expect",
  "ccpi",
  "ecpi",
  "fcpi",
  "hcpi"
)

cmd_token <- paste0("_m_",cmdtype,"_")
file_token_map <- c(
  setNames(cmd_variant, cmd_token),
  "_mpi_"            = "mpi",
  "_ppi_infexpcf_"   = "ppi_expect",
  "_ppi_intermed_"   = "ppi_intermed",
  "_ppi_investment_" = "ppi_inv",
  "_ppi_consumer_"   = "ppi_cons",
  "_ppi_manuf_"      = "ppi_manuf",
  "_ppi_ctot_"       = "ppi_tot",
  "_hcpi_infexpcf_"  = "hcpi_expect",
  "_ccpi_"           = "ccpi",
  "_ecpi_"           = "ecpi",
  "_fcpi_"           = "fcpi",
  "_hcpi_"           = "hcpi"
)

custom_titles <- c(
  setNames(cmd_variant, cmd_variant),
  mpi          = "import_price",
  ppi_expect   = "ppi_expect",
  ppi_intermed = "ppi_intermed_goods",
  ppi_inv      = "ppi_invest_goods",
  ppi_cons     = "ppi_consum_goods",
  ppi_manuf    = "ppi_manufact_prods",
  ppi_tot      = "ppi_total",
  hcpi_expect  = "headline_cpi_expect",
  ccpi         = "core_cpi",
  ecpi         = "energy_cpi",
  fcpi         = "food_cpi",
  hcpi         = "headline_cpi"
)

color_palette <- colorRampPalette(c("darkblue", "brown"))(length(var_order))
custom_colors <- setNames(color_palette, var_order)

## aux functions
detect_variable <- function(path) {
  fname <- basename(path)
  hits <- names(file_token_map)[vapply(
    names(file_token_map),
    function(tok) grepl(tok, fname, fixed = TRUE),
    logical(1)
  )]
  if (length(hits) == 0) {
    warning("No variable match found for file: ", fname)
    return(NA_character_)
  }
  if (length(hits) > 1) {
    hits <- hits[which.max(nchar(hits))]
  }
  unname(file_token_map[[hits]])
}

process_excel_file <- function(file_path) {
  data <- read_excel(file_path, col_names = FALSE,
                     .name_repair = "unique_quiet")
  
  horizon <- seq_len(ncol(data) - horizonback)
  
  upper_ci <- as.numeric(data[2, ])[seq_along(horizon)]
  mean_estimate <- as.numeric(data[3, ])[seq_along(horizon)]
  lower_ci <- as.numeric(data[4, ])[seq_along(horizon)]
  
  file_name <- tools::file_path_sans_ext(basename(file_path))
  
  data.frame(
    Horizon = horizon,
    Upper_CI = upper_ci,
    Mean_Estimate = mean_estimate,
    Lower_CI = lower_ci,
    File = rep(file_name, length(horizon)),
    stringsAsFactors = FALSE
  )
}

## process each file in the folder
df_combined <- map(file_paths, function(fp) {
  v <- detect_variable(fp)
  if (is.na(v)) return(NULL)
  process_excel_file(fp) %>%
    mutate(Variable = v)
}) %>%
  list_rbind() %>%
  filter(!is.na(Variable)) %>%
  mutate(Variable = factor(Variable, levels = var_order))

df_combined_long <- df_combined %>%
  rename(h = Horizon, mean = Mean_Estimate, up = Upper_CI, low = Lower_CI) %>%
  pivot_longer(
    cols = c(mean, up, low),
    names_to = "type",
    values_to = "value"
  ) %>%
  mutate(Variable = factor(Variable, levels = var_order))

bounds <- df_combined_long %>%
  filter(type %in% c("low", "up")) %>%
  pivot_wider(names_from = type, values_from = value) %>%
  mutate(
    ymax = pmax(up, low),
    ymin = pmin(up, low),
    Variable = factor(Variable, levels = var_order)
  )

# plot
bands_grid_plot <- ggplot() +
  geom_line(
    data = df_combined_long %>% filter(type == "mean"),
    aes(x = h, y = value, color = Variable, group = interaction(Variable, File)),
    linetype = "solid",
    linewidth = 1
  ) +
  geom_ribbon(
    data = bounds,
    aes(x = h, ymin = ymin, ymax = ymax, fill = Variable, group = interaction(Variable, File)),
    alpha = 0.2
  ) +
  scale_color_manual(values = custom_colors) +
  scale_fill_manual(values = custom_colors) +
  labs(x = NULL, y = NULL, color = NULL, fill = NULL) +
  geom_hline(yintercept = 0, linetype = "solid", color = "gray") +
  theme_light() +
  theme(
    plot.title = element_text(size = 10),
    legend.position = "none",
    strip.background = element_rect(fill = "#D9D9D9", color = "#D9D9D9"),
    strip.text = element_text(color = "black", size = 10, face = "bold")
  ) +
  facet_wrap(~ Variable, scales = "free_y", labeller = labeller(Variable = custom_titles))

out_path <- file.path(folder_res, paste0(fig_name, ".png"))
png(out_path, width = 8, height = 4, units = "in", res = 300)
print(bands_grid_plot)
dev.off()

}