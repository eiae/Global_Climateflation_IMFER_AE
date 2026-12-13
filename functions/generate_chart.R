generate_chart <- function(output, shock_scale, horizon, shock_var, endog_var, region_colors, state1, state2, nl=FALSE) {

  if (nl == FALSE) {
    # prepare data for charting by looping over each element in the output list
    chart_data <- lapply(names(output), function(name) {
      plot_mean <- data.table::transpose(output[[name]][2, , drop=FALSE])
      colnames(plot_mean) <- paste0(name, "_mean")
      
      plot_low <- data.table::transpose(output[[name]][1, , drop=FALSE])
      colnames(plot_low) <- paste0(name, "_low")
      
      plot_up <- data.table::transpose(output[[name]][3, , drop=FALSE])
      colnames(plot_up) <- paste0(name, "_up")
      
      # Combine into a single data frame for each element
      chart_element <- data.frame(h = 1:horizon, plot_low, plot_mean, plot_up)
      chart_element
    })
    
    # combine all elements into a single data frame for plotting
    chart <- Reduce(function(x, y) merge(x, y, by = "h", all = TRUE), chart_data)
    chart_long <- chart %>%
      pivot_longer(-h, names_to = c("group", "type"), names_sep = "_", values_to = "value")
    
    # prepare bounds for ribbon plotting
    bounds <- chart_long %>% 
      filter(type %in% c("low", "up")) %>%
      pivot_wider(names_from = type, values_from = value) %>%
      mutate(
        ymax = pmax(up, low),
        ymin = pmin(up, low)
      )
    
    # main chart with all regions
    chart_plot <- ggplot() +
      geom_line(data = chart_long %>% filter(type == "mean"), 
                aes(x = h, y = value, color = group), linetype = "solid", linewidth=1) +
      geom_line(data = chart_long %>% filter(type == "low"), 
                aes(x = h, y = value, color = group), linetype = "dashed") +
      geom_line(data = chart_long %>% filter(type == "up"), 
                aes(x = h, y = value, color = group), linetype = "dashed") +
      geom_ribbon(data = bounds, aes(x = h, ymin = ymin, ymax = ymax, fill = group), alpha = 0.2) +
      scale_color_manual(values = region_colors, name = "Regions") +  
      scale_fill_manual(values = region_colors, name = "Regions") + 
      labs(x = NULL, y = NULL, color = "Regions", fill = "Regions") +
      geom_hline(yintercept = 0, linetype = "solid", color = "gray") +
      theme_light() +
      scale_x_continuous(breaks = seq(0, horizon, by = 6)) +
      ggtitle(paste0("Local projections response of ", endog_var, " to ", shock_scale, 
                     " units ", shock_var, " shock")) +
      theme(plot.title = element_text(size = 10))
  
    } else if (nl == TRUE) {
  
      # prepare data for charting by looping over each element in the output list
      chart_data <- lapply(names(output), function(name) {
        plot_mean_s1 <- data.table::transpose(output[[name]][2, , drop=FALSE])
        colnames(plot_mean_s1) <- paste0(name, "_mean_", state1)
        
        plot_low_s1 <- data.table::transpose(output[[name]][1, , drop=FALSE])
        colnames(plot_low_s1) <- paste0(name, "_low_", state1)
        
        plot_up_s1 <- data.table::transpose(output[[name]][3, , drop=FALSE])
        colnames(plot_up_s1) <- paste0(name, "_up_", state1)
        
        plot_mean_s2 <- data.table::transpose(output[[name]][5, , drop=FALSE])
        colnames(plot_mean_s2) <- paste0(name, "_mean_", state2)
        
        plot_low_s2 <- data.table::transpose(output[[name]][4, , drop=FALSE])
        colnames(plot_low_s2) <- paste0(name, "_low_", state2)
        
        plot_up_s2 <- data.table::transpose(output[[name]][6, , drop=FALSE])
        colnames(plot_up_s2) <- paste0(name, "_up_", state2)
        
        # Combine into a single data frame for each element
        chart_element <- data.frame(h = 1:horizon, plot_low_s1, plot_mean_s1, plot_up_s1,  
                                    plot_low_s2, plot_mean_s2, plot_up_s2)
        
        # Add group identifier (name) to all columns except 'h'
        #colnames(chart_element)[-1] <- paste(name, colnames(chart_element)[-1], sep = "_")
      })
      
      # combine all elements into a single data frame for plotting
      chart <- Reduce(function(x, y) merge(x, y, by = "h", all = TRUE), chart_data)
      chart_long <- chart %>%
        pivot_longer(-h, names_to = c("group", "type", "state"), names_sep = "_", values_to = "value")
      
      # prepare bounds for ribbon plotting
      bounds_s1 <- chart_long %>%
        filter(state == state1 & type %in% c("low", "up")) %>%
        pivot_wider(names_from = type, values_from = value) %>%
        mutate(
          ymax = pmax(up, low, na.rm = TRUE),
          ymin = pmin(up, low, na.rm = TRUE)
        )
      
      bounds_s2 <- chart_long %>%
        filter(state == state2 & type %in% c("low", "up")) %>%
        pivot_wider(names_from = type, values_from = value) %>%
        mutate(
          ymax = pmax(up, low, na.rm = TRUE),
          ymin = pmin(up, low, na.rm = TRUE)
        )
      
      # main chart with all regions
      chart_plot <- ggplot() +
        geom_line(data = chart_long %>% filter(state == state1 & type == "mean"), 
                  aes(x = h, y = value, color = state), linetype = "solid", linewidth=1) +
        geom_ribbon(data = bounds_s1, aes(x = h, ymin = ymin, ymax = ymax, fill = state), alpha = 0.1) +
        
        geom_line(data = chart_long %>% filter(state == state2 & type == "mean"), 
                  aes(x = h, y = value, color = state), linetype = "solid", linewidth=1) +
        geom_ribbon(data = bounds_s2, aes(x = h, ymin = ymin, ymax = ymax, fill = state), alpha = 0.1) +
        
        scale_color_manual(values = region_colors, name = "Category") +  
        scale_fill_manual(values = region_colors, name = "Category") + 
        labs(x = NULL, y = NULL, color = "Category", fill = "Category") +
        geom_hline(yintercept = 0, linetype = "solid", color = "gray") +
        theme_light() +
        scale_x_continuous(breaks = seq(0, horizon, by = 6)) +
        ggtitle(paste0("Local projections response of ", endog_var, " to ", shock_scale, 
                       " units ", shock_var, " shock ", "by category")) +
        theme(plot.title = element_text(size = 10), legend.position = "bottom")

    }
  
  return(list(chart = chart_plot))
}