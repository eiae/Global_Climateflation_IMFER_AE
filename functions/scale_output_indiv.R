scale_output_indiv <- function(res, shock_scale, nl = FALSE) {
  
  if (nl == TRUE) {
    # scale output data
    output <- as.data.frame(rbind(res[["irf_s1_low"]] * shock_scale,
                                  res[["irf_s1_mean"]] * shock_scale,
                                  res[["irf_s1_up"]] * shock_scale,
                                  res[["irf_s2_low"]] * shock_scale,
                                  res[["irf_s2_mean"]] * shock_scale,
                                  res[["irf_s2_up"]] * shock_scale))
  } else if (nl == FALSE) {
    # scale output data
    output <- as.data.frame(rbind(res[["irf_lin_low"]] * shock_scale,
                                  res[["irf_lin_mean"]] * shock_scale,
                                  res[["irf_lin_up"]] * shock_scale))
  }
  return(output)
}