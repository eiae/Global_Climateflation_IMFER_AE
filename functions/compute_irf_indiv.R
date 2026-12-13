compute_irf_indiv <- function(endog_data, shock_data, exog_data, contemp_data, instr_data, state_data, lags, confidence, horizon, iv=FALSE, nl=FALSE, optlag_flag=FALSE) {
  
  # check if IV
  if (iv == FALSE) {
    
    # check if non-linear  
    if (nl == FALSE) {
      if (optlag_flag == FALSE) {
      # run LP
      res <- lpirfs::lp_lin_iv(
        endog_data = endog_data, 
        cumul_mult = TRUE, 
        use_nw = TRUE,
        lags_endog_lin = 0, # use opt lags in FD specification (since CIRF imply log-level endog variable)
        shock = shock_data, 
        trend = 0,
        contemp_data = contemp_data,
        exog_data = exog_data,  # include FD of endog variable together with FD of exog variables
        lags_exog = lags,  #  use optimal lags of endog at h=1 for lagged endog & exog variables
        confint = confidence, # 1.67 or 1.96
        hor = horizon,
      )
      } else if (optlag_flag == TRUE) {
      # run LP for optimal lag -> choose opt lag from h=1
      res <- lpirfs::lp_lin_iv(
        endog_data = endog_data, 
        cumul_mult = FALSE, # only works for non-CIRF
        use_nw = TRUE,
        lags_endog_lin = NaN,
        lags_criterion = 'AICc', #'BIC', 'AICc'
        max_lags = 12,
        shock = shock_data, 
        trend = 0,
        contemp_data = contemp_data,
        exog_data = exog_data,
        lags_exog = lags,  # include shock_key since aggregated shock could be autocorrelated 
        confint = confidence, # 1.67 or 1.96
        hor = horizon,
      )
      }
    } else if (nl == TRUE) {
      # run non-linear LP
      res <- lpirfs::lp_nl_iv(
        endog_data = endog_data, 
        cumul_mult = TRUE, 
        use_nw = TRUE,
        lags_endog_lin = 0,
        shock = shock_data, 
        trend = 0,
        contemp_data = contemp_data,
        exog_data = exog_data,  # includes fd of endog and exog variables
        lags_exog = lags, #shock_key not necessary since direct shock not autocorrelated
        
        switching = state_data,
        use_logistic = FALSE,
        use_hp = FALSE,
        lag_switching = FALSE,
        gamma = NULL,
        
        confint = confidence, # 1.67 or 1.96
        hor = horizon,
      )
    }
  } else if (iv == TRUE) {
    # run LP-IV
    res <- lpirfs::lp_lin_iv(
      endog_data = endog_data, 
      cumul_mult = TRUE, 
      use_nw = TRUE,
      lags_endog_lin = 0,
      shock = shock_data, 
      trend = 0,
      contemp_data = contemp_data,
      exog_data = exog_data,
      lags_exog = lags, # include shock_key since indirect shock could be autocorrelated (commidity growth rates)
      # lags_criterion = NaN,
      # max_lags = NaN,

      instrum = instr_data,
      use_twosls = TRUE,
      
      confint = confidence, # 1.67 or 1.96
      hor = horizon,
    )

  }
  
  return(res)
}
