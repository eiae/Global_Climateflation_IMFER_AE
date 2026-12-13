
# load global data
# ==============================================================================

filename <- "data_macro_wide_global"  
panel_long <- read_excel(paste0(WD,"data/", filename, ".xlsx")) 
panel_long$date <- as.Date(panel_long$date, format = "%d/%m/%Y")

# pivot to wide for LP
panel_wide <- panel_long 

# clean names
names(panel_wide) <- make.names(names(panel_wide), unique = TRUE)


# Data setup
# ==============================================================================

## define variable keys
endog_key <- c("agri_pcp", "food_pcp")
exog_key <- c("Energy", "IGREA", "MSCI", "NFCI", "TPU", "GSCPI", "EPU", "GPR", "CPU")

contemp_key <- c("ttrend")

shock_key <- c("agg_shock_coinc")

iv_flag <- FALSE 
nl_flag <- FALSE  
optlag_flag <- FALSE 

## region
regionid <- "isomap"  
regions <- c("GLOB") 
region_colors = setNames("black", "GLOB")


# Model setup
# ==============================================================================

variant <- paste0("global_commodities")

# model specs
shock_scale <- 1  # set shock scale
lags <- 12  
confidence <- 1.645 # 1.645 90% CI; 1 <- 68% CI
horizon <- 48 # 3 years 


# Wrangle data for models  
# ==============================================================================

res <- list()
output <- list()
excels <- list()
charts <- list()
results <- list()

## plot model variables before transformation
plot_var <- c(endog_key, exog_key, contemp_key, shock_key)
cc_example <- "GLO"

plot_variables(panel_wide, plot_var, cc_example, "blue", "data", variant, folder)


# transform variables
panel_model <- panel_wide %>%
  mutate(
  across(all_of(endog_key), ~ 100 * log(.))
  )

panel_model <- panel_model %>%
  mutate(
    across(all_of(exog_key), ~ c(NaN, diff(.))) 
  ) %>%
  ungroup()

# plot model variables after transformation
plot_variables(panel_model, plot_var, cc_example, "black", "model", variant, folder)

# define start and end of sample based on panel model
start <- panel_model %>% summarize(first_date = min(date, na.rm = TRUE)) %>% pull(first_date)
end <- panel_model %>% summarize(last_date = max(date, na.rm = TRUE)) %>% pull(last_date)

# set shock in terms of STD
shock_sd <- sd(panel_model[[shock_key]], na.rm = TRUE)  
panel_model[[shock_key]] <- panel_model[[shock_key]] / shock_sd 

# check
# check_std <- panel_model %>% filter(country=="GLO")
# sd(check_std[[shock_key]][1:nrow(check_std)])


# Estimate models 
# ==============================================================================

## automatize estimation (loop over variables)
tic("looping time")

# outer loop over endog variables
for (j in endog_key) { 
  
  # select opt lag 
  lags_opt <- lags
  
  # inner loop over regions  
  for (k in regions) {
    
    # filter dates and region
    panel <- panel_model %>% 
      filter(date >= start, date <= end)  #%>%
    
    ## decompose into groups of variables
    shock <- panel[2:nrow(panel), shock_key] # [shock_key]  
    endog <- panel[2:nrow(panel), j]  # [j]
    contemp <- panel[2:nrow(panel), contemp_key] # [contemp_key]
    instr <- NULL
    state <- NULL
    
    # exclude policy rate of doing first differencing
    endog_diff <- as.data.frame(lapply(panel[j], function(col) c(NaN, diff(col))))
    exog <- as_tibble(cbind(endog_diff, panel[shock_key], panel[exog_key]))  # include lags of shock
    exog <- exog[2:nrow(panel), ]
    
    # compute IRF
    res[[k]] <- compute_irf_indiv(endog, shock, exog, contemp, instr, state, lags_opt, confidence, horizon, iv_flag, nl_flag, optlag_flag)
    
    # scale output
    output[[k]] <- scale_output_indiv(res[[k]], shock_scale, nl_flag)
    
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
  png(paste0("Results/", folder, names(charts[i]), "_", variant, ".png"), width = 8, height = 4, units = 'in', res = 300)  #  "_", variant,
  print(charts[[i]]$chart)
  dev.off()

  # save irf as xls
  write.xlsx(excels[[i]],
             file = paste0("Results/", folder, "output_", names(excels[i]),"_", variant,  ".xlsx"),  #"_", variant,
             overwrite = TRUE)
  
}

cat("Time elapsed:", round(elapsed_minutes, 2), "minutes\n")



