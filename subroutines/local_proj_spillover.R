
# load spillover data
# ==============================================================================

filename <- "data_macro_long_spillover"  
panel_long <- read_csv(paste0(WD,"data/",filename,".csv"), show_col_types = FALSE)
# panel_long$date <- as.Date(panel_long$date, format = "%d/%m/%Y")
panel_long$date <- as.Date(paste0(substr(panel_long$date, 1, 6), ifelse(as.integer(substr(panel_long$date, 7, 8)) >= 69, "19", "20"), substr(panel_long$date, 7, 8)), format = "%d-%m-%Y")

iso_mapping <- read_csv(paste0(WD,"data/iso_mapping.csv"), show_col_types = FALSE) 
lag_order <- read_csv(paste0(WD,"data/lagorder_lp_country_individual.csv"), show_col_types = FALSE) 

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

# commodity groups
cmd_list <- c("agri", "food")

for (cmdtype in cmd_list) {
  
folder_out <- paste0(folder, cmdtype, "/")

# countries
country_list <- c("USA")

for (cc in country_list) {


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


## country-specific spillover spec

# filter target country
panel_wide <- panel_wide %>% filter(country == cc)

# optimal lag based on running aux VAR with variables of LP specification and select lag order based on min AIC (Montiel-Olea, Plagborg-Moller, Qian, Wolf (2025)): https://arxiv.org/abs/2503.17144
optlag_flag <- FALSE
lag_cc <- lag_order %>% filter(country == cc & cmd == cmdtype)  

int_prices <- c(paste0("m_",cmdtype))

endog_list_spec <- list(
  "USA" = c("hcpi", "fcpi", "ecpi", "ccpi", "ppi", "mpi", "ppi_consumer", "ppi_investment", "ppi_intermed", "ppi_manuf", "hcpi_infexpcf", "ppi_infexpcf") 
)

dom_prices <- endog_list_spec[[cc]]

ctrl_list_spec <- list(
  "USA" = paste0("tempshock_", c("CAN", "MEX"))
)
neigh_shocks <- ctrl_list_spec[[cc]]


## define variable keys
suffix = "_ctot"

endog_key <- paste0(c(int_prices, dom_prices) , suffix) 

dom_shock <- paste0("tas_shock_coinc", suffix)  

exog_cc <- c(paste0(c("reer", "ind_prod", "policy_rate"), suffix), dom_shock, neigh_shocks) 
exog_gl <- c("Energy", "IGREA", "MSCI", "NFCI", "TPU", "GSCPI", "EPU", "GPR", "CPU")  
exog_key <- c(exog_cc, exog_gl)

contemp_key <- c("ttrend", dom_shock, neigh_shocks)  

shock_key <- c(paste0("tas_shock_coinc_cmdexport_aggexown_noneigh_", cmdtype,  suffix))

state_key <- c()
nl_flag <- FALSE

instr_key <- c() 
iv_flag <- FALSE

all_key <- c(endog_key, contemp_key, exog_key, shock_key, instr_key, state_key)

regionid <- "isomap"  
regions <- c("GLOB") 
region_colors = setNames("black", "GLOB")  

# state 1 <-> dummy = 0; state 2 <-> dummy = 1
state1 <- ""
state2 <- ""

# SA function
sa_adjust <- function(series, dates) {
  non_na_idx <- which(!is.na(series))  # Indices of non-NA values
  series_non_na <- na.omit(series)  # Remove NAs for SA computation
  start_year <- year(dates[min(non_na_idx)])  # Get start year
  start_month <- month(dates[min(non_na_idx)])  # Get start month
  ts_data <- ts(series_non_na, start = c(start_year, start_month), frequency = 12)
  sa <- final(seas(ts_data, x11=list()))  # list(seasonalma="s3x15", sigmalim = c(2.5, 3.5), trendma=13
  #sa <- tryCatch(final(seas(ts_data, x11=list(seasonalma="s3x35"))), error = function(e) series) # Handle errors
  m <- tryCatch(seas(ts_data, x11 = list()),
                error = function(e) { message("seas failed: ", conditionMessage(e)); NULL })
  if (is.null(m)) return(series)
  sa <- final(m)
  sa_series <- series # Keep original structure
  sa_series[non_na_idx] <- sa # Replace only non-NA values with SA results
  
  return(sa_series) 
}


# Model setup
# ==============================================================================

variant <- paste0(cc, "_spillover_effects") 

# model specs
shock_scale <- 1  # set shock scale
#lags <- setNames(lag_cc$lag, lag_cc$var)  # optimal lag based on VAR results
lags <- 6  # 6, 12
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
plot_var <- c(endog_key, exog_key, contemp_key, shock_key, instr_key) # instr_key
cc_example <- cc

plot_variables(panel_wide, plot_var, cc_example, "blue", "data", variant, folder)


# transform variables
panel_model_temp <- panel_wide %>%
  group_by(country) %>%
  mutate(
    # unit adjustments
    !!sym(paste0("ind_prod", suffix)) := c(!!sym(paste0("ind_prod", suffix)))/1000000000,
    
    # seasonal adjustment
    # for individual countries
    if (paste0("ppi", suffix) %in% endog_key) {
      across(all_of(c(paste0("hcpi", suffix), paste0("ecpi", suffix), paste0("fcpi", suffix), paste0("ccpi", suffix), paste0("ppi", suffix))), ~ sa_adjust(., date))
    } else {
      across(all_of(c(paste0("hcpi", suffix), paste0("ecpi", suffix), paste0("fcpi", suffix), paste0("ccpi", suffix))), ~ sa_adjust(., date))
    }

  ) %>%
  ungroup()


panel_model <- panel_model_temp %>%
  group_by(country) %>%
  mutate(
    # transformations
    if (optlag_flag == TRUE) {
      # log-growth endog
      across(all_of(setdiff(endog_key, c(paste0("hcpi_infexpcf", suffix), paste0("ppi_infexpcf", suffix)))), ~ c(NaN, 100 * diff(log(.))))

    } else if (optlag_flag == FALSE) {
      # log-level endog
      across(all_of(setdiff(endog_key, c(paste0("hcpi_infexpcf", suffix), paste0("ppi_infexpcf", suffix)))), ~ 100 * log(.))
    }
  ) %>%
  ungroup()

panel_model <- panel_model %>%
  group_by(country) %>%
  mutate(
    # transformations
    # fd exog
    across(all_of(setdiff(exog_key, c(paste0("policy_rate", suffix), dom_shock, neigh_shocks))), ~ c(NaN, diff(.))) 
  ) %>%
  ungroup()

# plot model variables after transformation
plot_variables(panel_model, plot_var, cc_example, "black", "model", variant, folder)

# define start and end of sample based on panel model
start <- panel_model %>% summarize(first_date = min(date, na.rm = TRUE)) %>% pull(first_date)
end <- panel_model %>% summarize(last_date = max(date, na.rm = TRUE)) %>% pull(last_date)

panel_check <- panel_model[ , c("date", "country", all_key)]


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


# Estimate models 
# ==============================================================================

## automatize estimation (loop over variables)
tic("looping time")

# outer loop over endog variables
for (j in endog_key) { 
  
  # select opt lag 
  #lags_opt <- lags[[j]]
  lags_opt <- lags
  
  # inner loop over regions  
  for (k in regions) {
    
    # filter dates and region
    panel <- panel_model %>% 
      filter(date >= start, date <= end)  

    ## decompose into groups of variables
    shock <- panel[shock_key]  #[2:nrow(panel), ]
 
    endog <- panel[j]  #[2:nrow(panel), ]
    contemp <- panel[contemp_key]  #[2:nrow(panel), ]
    
    instr <- NULL  # when activating instrument need to make sure there are non NaN!
    state <- NULL
    
    # exclude policy rate of doing first differencing
    if (optlag_flag == TRUE) {
      exog <- panel[exog_key]
    } else if (optlag_flag == FALSE) {
      endog_diff <- as.data.frame(lapply(panel[j], function(col) c(NaN, diff(col))))
      exog <- as_tibble(cbind(endog_diff, panel[shock_key], panel[exog_key]))  # include lags of shock
    }
    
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
  png(paste0("Results/", folder_out, names(charts[i]), "_", variant, ".png"), width = 8, height = 4, units = 'in', res = 300)  
  print(charts[[i]]$chart)
  dev.off()
  
  # save irf as xls
  write.xlsx(excels[[i]],
             file = paste0("Results/", folder_out, "output_", names(excels[i]),"_", variant,  ".xlsx"),  
             overwrite = TRUE)
}

cat("Time elapsed:", round(elapsed_minutes, 2), "minutes\n")

} # close country loop

} # close commodity group loop
