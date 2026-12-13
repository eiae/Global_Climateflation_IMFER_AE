%% stratified local proj

% build interaction term with demeaned state
Z_lag = lagmatrix(Z, 1);  
Z_avg = mean(Z_lag, 'omitnan');
Z_demean = Z_lag - Z_avg;

interaction = S .* Z_demean; 
S_array = [S interaction];  % linear shock & interaction

% create a grid of percentiles of Z to use as conditioning state -> time-varying response based on grid values of conditioning regressor
perc = 10:10:90;                          
p_vals = prctile(Z_lag(:), perc);  % values of states at different pctiles
%disp([perc' p_vals'])

% build demeaned controls for interaction terms with shock (avoid including
% domestic and neighboring temp shock as interaction)
q = 1;
exoginteractidx = find(ismember(df.varname, [strcat(cc,setdiff(exog_key, [exog_gl, dom_shocks, neigh_shocks]),suffix), strcat(cc,exog_gl)]));
X_interact = df.data(:, exoginteractidx);  % exogenous/controls variables
X_interact_lag  = lagmatrix(X_interact, 1:q);  
X_interact_demean  = X_interact_lag - mean(X_interact_lag, 1, 'omitnan');    % demean each control column
ctrl_interact = S .* X_interact_demean;    


% run lp
results_strat = struct();
ynames = df.varname(endogidx);

for i = 1:length(ynames)
    name = endog_key{i};
    ctrl = [v, Z_demean, lagmatrix([[NaN; diff(y(:,i))], S, X, Z_lag], 1:p), ctrl_interact];   % endog var as fd
    
    for j = 1:length(p_vals)
        pv   = p_vals(j);
        R    = [1, pv - Z_avg];  % condition on a particular deviation from the mean (comes from the IRF, take derivative)
        pkey = sprintf('p%02d', perc(j));
        
        % strat
        res_strat = lp_stratification(y(:,i), ctrl, S_array, H, hStart, lpMode, c, R);
        results_strat.(name).(pkey).percentile  = perc(j);
        results_strat.(name).(pkey).state_value = pv;
        results_strat.(name).(pkey).label       = name;
        results_strat.(name).(pkey).h           = res_strat.h;
        results_strat.(name).(pkey).beta        = res_strat.irf;     % .irf not .beta
        results_strat.(name).(pkey).se          = res_strat.se_irf;  % .se_irf not .se
        results_strat.(name).(pkey).upper       = res_strat.irf + ci * res_strat.se_irf;
        results_strat.(name).(pkey).lower       = res_strat.irf - ci * res_strat.se_irf;
    end

end

%% plot results

plotTitles = strrep(endog_key, '_', ' ');

nPlots = numel(ynames);
nCols = ceil(sqrt(nPlots));
nRows = ceil(nPlots / nCols);
nP     = numel(perc);

darkBlue = [0 0 0.5];
endColor = strat_color;       
cmap = [linspace(darkBlue(1), endColor(1), nP).', ...
        linspace(darkBlue(2), endColor(2), nP).', ...
        linspace(darkBlue(3), endColor(3), nP).']; 

figure

hLeg = gobjects(1, nP); % line handles for the legend
axLast = gobjects;

for i = 1:nPlots
    name = varKeys(i);
    r_strat = results_strat.(name);   % shorthand

    ax = subplot(nRows, nCols, i);
    hold on
    
    % line width increases with percentile
    for j = 1:nP
        pkey = sprintf('p%02d', perc(j));
        r    = r_strat.(pkey);         
        chart = plot(r.h, r.beta, ...
             'Color', cmap(j,:), ...
             'LineWidth', 1.5);

        % keep first-panel handles for the legend
        if i == 1
            hLeg(j) = chart;         
        end
    end      

    yline(0, 'k--', 'LineWidth', 1);
    %xlabel('Horizon',     'FontSize', 12)
    %ylabel('Coefficient', 'FontSize', 12)
    title(varTitles(i), 'FontSize', 14, 'Interpreter', 'none')
    
    grid on
    box on
    hold off
    if i == nPlots, axLast = ax; end
end
legLabels = arrayfun(@(q) sprintf('%d%%', q), perc, 'UniformOutput', false);
legCols   = ceil(nP/2);  % ~2 rows; raise for fewer rows / wider table
lgd = legend(hLeg, legLabels, 'NumColumns', legCols, 'Box', 'on');
title(lgd, 'SPEI percentiles')

posL = get(axLast, 'Position');               
lgd.Units = 'normalized';
lgd.Position(1) = posL(1) + posL(3) + 0.03;   
lgd.Position(2) = posL(2);

plotFilename = strcat(fig_state,'.png');
exportgraphics(gcf, fullfile(savepath, paperfig.spillover_state, plotFilename), 'Resolution', 300);


%% export results

for i = 1:length(ynames)
    name  = endog_key{i};
    r_strat = results_strat.(name);          

    excelFilenameStrat = strcat('output_', cc, shock_key, '_', name, ...
                                '_spillover_effects_state', variant, '.xlsx');
    excelPathStrat = fullfile(savepath, paperfig.spillover_state, folderfig, excelFilenameStrat);

    % start clean so old sheets from a previous run interfere
    if isfile(excelPathStrat)
        delete(excelPathStrat);
    end

    for j = 1:numel(perc)
        pkey = sprintf('p%02d', perc(j));
        r    = r_strat.(pkey);               
        nH   = numel(r.h) - 1;

        headerLabels = arrayfun(@(x) sprintf('V%d', x), 1:nH, 'UniformOutput', false);
        dataMatrixStrat = [r.lower(1:nH).'; r.beta(1:nH).'; r.upper(1:nH).'];
        T_strat = array2table(dataMatrixStrat, 'VariableNames', headerLabels);

        writetable(T_strat, excelPathStrat, 'Sheet', pkey, 'WriteVariableNames', true);
    end
end