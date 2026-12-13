plot_variables <- function(data, variables, cc, color, suffix, variant, folder) {
  
  data_cc <- data %>%
    filter(country == cc) 
  
  nrow <- ceiling(sqrt(length(variables)))
  ncol <- ceiling(length(variables) / nrow)
  
  png(paste0("Results/", folder, cc, "_vars_", suffix, "_", variant, ".png"), width = 15, height = 10, units = 'in', res = 300)
  
  plot_list <- list()
  for (var in variables) {
    plot_list[[var]] <- ggplot(data_cc, aes(x = date, y = .data[[var]])) +
      geom_line(color = color, linewidth = 1) +
      labs(x = "months", y = NULL, title = var) +
      theme_minimal() +
      theme(
        plot.title = element_text(hjust = 0.5),
        panel.grid.major = element_line(color = "gray", linetype = "dotted"),
        panel.grid.minor = element_blank()
      ) 
    #print(plot)
  }
  grid.arrange(grobs = plot_list, nrow = nrow, ncol = ncol)
  dev.off()

}