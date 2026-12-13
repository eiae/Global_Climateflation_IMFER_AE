
# plot IRF results
# ==============================================================================

# define folder path  and specs
data_plot <- list()
endog_var <- "ctot" 
shock_var <- "tas"
bracketname <- "" 
suffixname <- "LP_panel" 
horizonback <- 0  

folder_res <- paste0("Results/", folder) 
file_paths <- list.files(path = folder_res, pattern = "*.xlsx", full.names = TRUE)

custom_labels <- c("File1" = "comm_agri",
                   "File2" = "comm_food")

custom_vars <- c("Var1" = "comm_agri",
                 "Var2" = "comm_food")

if (model == "global") {
  custom_colors <- c("comm_agri" = "#9A32CD",
                     "comm_food" = "dodgerblue4")
  fig_name <- "Figure3a"
  
} else if (model == "panel") {
  custom_colors <- c("comm_agri" = "#D86DCD",
                     "comm_food" = "#4D93D9")
  fig_name <- "Figure3b"
}


# aux function to extract mean estimate and CI
process_excel_file <- function(file_path) {
  # read excel
  data <- read_excel(file_path, col_names = FALSE,
                     .name_repair = "unique_quiet")
  
  # generate horizon 
  horizon <- seq(1, (ncol(data)-horizonback))  
  
  # extract mean estimate and CI
  upper_ci <- as.numeric(data[2, ])  # Upper confidence interval
  upper_ci <- upper_ci[1:length(horizon)]  
  mean_estimate <- as.numeric(data[3, ])  # Mean estimate
  mean_estimate <- mean_estimate[1:length(horizon)]  
  lower_ci <- as.numeric(data[4, ])  # Lower confidence interval
  lower_ci <- lower_ci[1:length(horizon)]  
  
  # extract file name (without extension) as category
  file_name <- tools::file_path_sans_ext(basename(file_path))
  
  # create dataframe gourping
  df <- data.frame(
    Horizon = horizon,
    Upper_CI = upper_ci,
    Mean_Estimate = mean_estimate,
    Lower_CI = lower_ci,
    File = rep(file_name, length(horizon))  
  )
  
  return(df)
}


# process each file in the folder 
for (k in 1:length(names(custom_labels))) {
  data_plot[[custom_labels[[k]]]] <- process_excel_file(file_paths[k])
}

df_combined <- bind_rows(
  lapply(names(data_plot), function(label) {
    data_plot[[label]] %>%
      mutate(File = label)  
  })
)
df_combined <- df_combined %>%
  mutate(
    Variable = purrr::map_chr(File, function(file) {
      match <- purrr::detect(custom_vars, ~ grepl(.x, file))
      if (!is.null(match)) match else NA_character_
    })
  )


# plot
df_combined_long <- df_combined %>%
  rename(h = Horizon, mean = Mean_Estimate, up = Upper_CI, low = Lower_CI) %>%
  pivot_longer(cols = c(mean, up, low), 
               names_to = "type", 
               values_to = "value")

bounds <- df_combined_long %>%
  filter(grepl("comm_", File), type %in% c("low", "up")) %>%
  pivot_wider(names_from = type, values_from = value) %>%
  mutate(
    ymax = pmax(up, low),
    ymin = pmin(up, low)
  )

bands_grid_plot <- ggplot() +
  geom_line(data = df_combined_long %>% filter(grepl("comm_", File), type == "mean"), 
            aes(x = h, y = value, color = File), linetype = "solid", linewidth = 1) +
  geom_ribbon(data = bounds, 
              aes(x = h, ymin = ymin, ymax = ymax, fill = File), 
              alpha = 0.5, show.legend = FALSE) +  
  scale_color_manual(values = custom_colors) +  
  scale_fill_manual(values = custom_colors) +
  labs(x = NULL, y = NULL) +  
  geom_hline(yintercept = 0, linetype = "solid", color = "gray") +
  theme_light() +
  theme(axis.title = element_blank(),          
        legend.position = "none",
        legend.box = "horizontal",      
        plot.title = element_text(size = 10), 
        strip.background = element_rect(fill = "#D9D9D9", color = "#D9D9D9"), 
        strip.text = element_text(color = "black", size = 10, face = "bold")) 

bands_grid_plot <- bands_grid_plot + facet_wrap(~ Variable, scales = "free_y", ncol = 2)

png(paste0(folder_res, fig_name, ".png"), width = 10, height = 3, units = 'in', res = 300) 
print(bands_grid_plot)
dev.off()

