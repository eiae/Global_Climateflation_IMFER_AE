
# load panel data
# ==============================================================================

filename <- "data_macro_long_panel"  
panel_long <- read_csv(paste0(WD,"data/",filename,".csv"), show_col_types = FALSE)  
# panel_long$date <- as.Date(panel_long$date, format = "%d/%m/%Y")
panel_long$date <- as.Date(paste0(substr(panel_long$date, 1, 6), ifelse(as.integer(substr(panel_long$date, 7, 8)) >= 69, "19", "20"), substr(panel_long$date, 7, 8)), format = "%d-%m-%Y")

iso_mapping <- read_csv(paste0(WD,"data/iso_mapping.csv"), show_col_types = FALSE) 

# pivot to wide for LP
panel_wide_all <- panel_long %>%
  pivot_wider(
    names_from = variable,
    values_from = value,
    id_cols = c(date, country),
    values_fn = list(value = ~ unique(.))
  )

# clean names
names(panel_wide_all) <- make.names(names(panel_wide_all), unique = TRUE)


# Data setup
# ==============================================================================

## define variable set of interest
weather_src <- "era5wb"
sources <- c("ctot_data_ctot", paste0(weather_src,"_data_ctot"), "controls_data_ctot")

# pivot to wide for LP
panel_wide <- panel_long %>%
filter(source %in% sources) %>% 
pivot_wider(
  names_from = variable,
  values_from = value,
  id_cols = c(date, country),
  values_fn = list(value = ~ unique(.))
)

# clean names
names(panel_wide) <- make.names(names(panel_wide), unique = TRUE)

# check number of countries after pivoting
print(unique(panel_wide$country))
print(paste0("Number of countries: ", length(unique(panel_wide$country))))
panel_wide <- panel_wide %>% arrange(country, date)  # arrange by date


## define variable keys
panel_wide <- panel_wide[,c(2, 1, 3:length(panel_wide))]  # rearrange order for panel (first country, then date, then rest)
suffix = "_ctot"


endog_key <- paste0(c("m_agri", "m_food"), suffix)  # trade weight

exog_cc <- paste0(c("fx"), suffix)  
exog_gl <- c("Energy", "IGREA", "MSCI", "NFCI", "TPU", "GSCPI", "EPU", "GPR", "CPU") 
exog_key <- c(exog_cc, exog_gl)

contemp_key <- c("ttrend")  

shock_key <- paste0(c("tas_shock_coinc"), suffix)  

state_key <- c()
nl_flag <- FALSE

instr_key <- c() 
iv_flag <- FALSE

regionid <- "isomap"
regions <- c("GLOB")
region_colors = c("GLOB" = "black")

state1 <- ""
state2 <- ""


# Model setup
# ==============================================================================

variant <- paste0("panel_commodities")

# model specs
shock_scale <- 1  # set shock scale
lags <- 12
confidence <- 1.645 # 1.645 90% CI; 1 <- 68% CI
horizon <- 48  # 3 years 


# Wrangle data for models  
# ==============================================================================

res <- list()
output <- list()
excels <- list()
charts <- list()
results <- list()

## plot model variables before transformation
plot_var <- c(endog_key, exog_key, contemp_key, shock_key, instr_key) 
cc_example <- "USA"

plot_variables(panel_wide, plot_var, cc_example, "blue", "data", variant, folder)

# transform variables
panel_model <- panel_wide %>%
  group_by(country) %>%
  mutate(
  across(all_of(endog_key), ~ 100 * log(.)),
  ) %>%
  ungroup()

# plot model variables after transformation
plot_variables(panel_model, plot_var, cc_example, "black", "model", variant, folder)

# define start and end of sample based on panel model
start <- panel_model %>% summarize(first_date = min(date, na.rm = TRUE)) %>% pull(first_date)
end <- panel_model %>% summarize(last_date = max(date, na.rm = TRUE)) %>% pull(last_date)

# set shock in terms of STD
shock_std_by_country <- TRUE  # shocks std standardization by cross-section?

if (shock_std_by_country) {
  shock_sd_unit <- panel_model %>%  # calculate the standard deviation of the shock (within unit)
    group_by(country) %>%
    summarise(shock_sd = sd(get(shock_key), na.rm = TRUE))
  shock_panel_unit <- panel_model %>%
    left_join(shock_sd_unit, by = "country")
  panel_model[[shock_key]] <- panel_model[[shock_key]] / shock_panel_unit$shock_sd  # scale the shock variable by its standard deviation (within unit)

} else {
  shock_sd <- sd(panel_model[[shock_key]], na.rm = TRUE)  # calculate the standard deviation of the shock (overall)
  panel_model[[shock_key]] <- panel_model[[shock_key]] / shock_sd # scale the shock variable by its standard deviation (overall)

}

# check
check_std <- panel_model %>% filter(country=="ESP")
sd(check_std[[shock_key]])


# Estimate models 
# ==============================================================================

## automatize estimation (loop over variables)
tic("looping time")

# outer loop over endog variables
for (j in endog_key) { 

  # inner loop over regions  
  for (k in regions) {
    
    # filter dates and region
    panel <- panel_model %>% 
      filter(date >= start, date <= end)

    # compute IRF
    res[[k]] <- compute_irf(panel, j, shock_key, exog_key, contemp_key, instr_key, state_key, lags, confidence, horizon, iv_flag, nl_flag)
    
    # scale output
    output[[k]] <- scale_output(res[[k]], shock_scale, nl_flag)

  }

  # generate chart
  chart_plot <- generate_chart(output, shock_scale, horizon, shock_key, j, region_colors, state1, state2, nl_flag)

  # save result in excel, chart and results list
  excels[[paste0(shock_key, "_", j)]] <- output
  charts[[paste0(shock_key, "_", j)]] <- chart_plot
  results[[paste0(shock_key, "_", j)]] <- res
}

timer <- toc(log = TRUE, quiet = TRUE)
elapsed_seconds <- timer$toc - timer$tic
elapsed_minutes <- elapsed_seconds / 60


# Save results  
# ==============================================================================

## save charts and excels
for (i in 1:length(charts)){
  
  # save charts as png
  png(paste0("Results/", folder, names(charts[i]), "_", variant, ".png"), width = 8, height = 4, units = 'in', res = 300)
  print(charts[[i]]$chart)
  dev.off()
  
  # save irf as xls
  write.xlsx(excels[[i]],
           file = paste0("Results/", folder, "output_", names(excels[i]), "_", variant, ".xlsx"),
           # sheetName = paste0(i,"_",j),
           # colNames = TRUE,
           # rowNames = TRUE,
           # append = TRUE,
           overwrite = TRUE)
  
}

cat("Time elapsed:", round(elapsed_minutes, 2), "minutes\n")

