# ==============================================================================
# Estimating IRFs using local projections with identified shock
# ==============================================================================

# Replication of "The Global Effects of Climateflation"
# Main figures
# Figures 3a, 3b, 4

# Erik Andres-Escayola
# ==============================================================================

# housekeeping
rm(list = ls())


# set working directory
WD <- "D:/GITHUB/Global_Climateflation_IMFER_AE/" # adapt to your local path
setwd(WD)
getwd()


# load libraries
source(paste0(WD, "subroutines/", "libraries.R"))


# set configuration
config <- c("global", "panel", "spillover")

paperfig <- c("global"    = "Figure3a/",
              "panel"     = "Figure3b/",
              "spillover" = "Figure4/")

plotfig <- c("global"    = "bands",
             "panel"     = "bands",
             "spillover" = "bands_countries")

tic.clearlog()
script_times <- list()
tic("total_pipeline")


# estimate models and build figures
for (model in config) {
  
  folder <- paperfig[[model]]
  
  suppressWarnings({
    
  # run baseline local projections
  model_name <- paste0("local_proj_", model, ".R")
  cat(sprintf("\nRunning model: %s (%s)\n", model, model_name))
  
  tic(model_name)
  source(paste0(WD, "subroutines/", model_name))
  t1 <- toc(log = TRUE, quiet = TRUE)
  sec1 <- as.numeric(t1$toc - t1$tic)
  script_times[[model_name]] <- sec1
  cat(sprintf(" -> Finished %s in %.2f s\n", model_name, sec1))
      
  # plot results for paper
  plot_name <- paste0("plot_irf_", plotfig[[model]], ".R")
  cat(sprintf("Running plot script for model: %s (%s)\n", model, plot_name))
  
  tic(plot_name)
  source(paste0(WD, "subroutines/", plot_name))
  t2 <- toc(log = TRUE, quiet = TRUE)
  sec2 <- as.numeric(t2$toc - t2$tic)
  script_times[[plot_name]] <- sec2
  cat(sprintf(" -> Finished %s in %.2f s\n", plot_name, sec2))
  
  })

  final_tot <- toc(log = TRUE, quiet = TRUE)
  total_sec <- as.numeric(final_tot$toc - final_tot$tic)
  
  cat("\n--- Time elapsed per script ---\n")
  for (s_name in names(script_times)) {
    s_sec <- script_times[[s_name]]
    cat(sprintf("  - %s: %.2f sec (%.2f min)\n", s_name, s_sec, s_sec / 60))
  }
  cat(sprintf("Total elapsed time: %.2f sec (%.2f min)\n", total_sec, total_sec / 60))
}

