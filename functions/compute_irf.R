compute_irf <- function(panel, endog_data, shock_key, exog_key, contemp_key, instr_key, state_key, lags, confidence, horizon, iv=FALSE, nl=FALSE) {

  # check if IV
  if (iv == FALSE) {
    
    # check if non-linear  
    if (nl == FALSE) {
    # run panel LP
    res <- lpirfs::lp_lin_panel(
      data_set = panel,
      endog_data = endog_data, 
      cumul_mult = TRUE, 
      shock = shock_key, 
      diff_shock = FALSE,
      panel_model = "within", 
      panel_effect = "individual", 
      robust_cov = "vcovSCC",
      c_exog_data = c(contemp_key), 
      l_exog_data = c(shock_key), # c(shock_key, add_key)  # In principle not necessary since direct shock not autocorrelated (shock_key)
      lags_exog_data = lags,
      l_fd_exog_data = c(endog_data, exog_key),
      lags_fd_exog_data = lags,
      confint = confidence, # 1.67 or 1.96
      hor = horizon
    )
    } else if (nl == TRUE) {
     # run non-linear panel LP
      res <- lpirfs::lp_nl_panel(
        data_set = panel,
        endog_data = endog_data, 
        cumul_mult = TRUE, 
        shock = shock_key, 
        diff_shock = FALSE,
        panel_model = "within", 
        panel_effect = "individual", 
        robust_cov = "vcovSCC",
        l_exog_data = shock_key,   # In principle not necessary since direct shock not autocorrelated (shock_key)
        lags_exog_data = lags,
        l_fd_exog_data = c(endog_data, exog_key),
        lags_fd_exog_data = lags,
        
        switching = state_key,
        use_logistic = FALSE,
        use_hp = FALSE,
        lag_switching = FALSE,
        gamma = NULL,
        
        confint = confidence, # 1.67 or 1.96
        hor = horizon
      )
    }
  } else if (iv == TRUE) {
    # run panel LP-IV
    res <- lpirfs::lp_lin_panel(
      data_set = panel,
      endog_data = endog_data, 
      cumul_mult = TRUE, 
      shock = shock_key, 
      diff_shock = FALSE,
      panel_model = "within", 
      panel_effect = "individual", 
      robust_cov = "vcovSCC",
      
      iv_reg = TRUE,
      instrum = instr_key,
      
      c_exog_data = c(contemp_key), 
      l_exog_data = c(shock_key),  #shock_key yes since seasonaldiff variable is autocorrelated
      lags_exog_data = lags,
      l_fd_exog_data = c(endog_data, exog_key),
      lags_fd_exog_data = lags,
      confint = confidence, # 1.67 or 1.96
      hor = horizon
    )
  }
  
  return(res)
}
