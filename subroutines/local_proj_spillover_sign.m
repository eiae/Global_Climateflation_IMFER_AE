%% sign local proj

% build shock sign variable
S_pos = S;
S_pos(S < 0) = 0;  % postive values only (set negative to zero)

S_array = [S, S_pos]; 

% define sign asymmetry terms
R_pos = [1,1];  % linear combination to have positive shock (selector vec: first coeff + second coeff)
R_neg = [1,0];  % linear combination to have negative shock (selector vec: first coeff + 0)
R_diff = [0,1];  % linear combination to have difference between sign effect (selector vec: 0 + second coeff)


% run lp
results_pos = struct();
results_neg = struct();
results_diff = struct();
ynames = df.varname(endogidx);

for i = 1:length(ynames)
    
    ctrl = [v, lagmatrix([[NaN; diff(y(:,i))], S, X], 1:p)];  % endog var as fd
    
    % sign   
    res_pos = lp_sign(y(:,i), ctrl, S_array, H, hStart, lpMode, c, R_pos);
    res_neg = lp_sign(y(:,i), ctrl, S_array, H, hStart, lpMode, c, R_neg);
    res_diff = lp_sign(y(:,i), ctrl, S_array, H, hStart, lpMode, c, R_diff);

    name = endog_key{i};
    results_pos.(name).label = name;
    results_pos.(name).h     = res_pos.h;
    results_pos.(name).beta  = res_pos.irf;  % .irf not .beta
    results_pos.(name).se    = res_pos.se_irf;  % .se_irf not .se
    results_pos.(name).upper = results_pos.(name).beta + ci * results_pos.(name).se;
    results_pos.(name).lower = results_pos.(name).beta - ci * results_pos.(name).se;
    
    results_neg.(name).label = name;
    results_neg.(name).h     = res_neg.h;
    results_neg.(name).beta  = res_neg.irf * (-1);  % (!) flip sign for comparison 
    results_neg.(name).se    = res_neg.se_irf;
    results_neg.(name).upper = results_neg.(name).beta + ci * results_neg.(name).se;
    results_neg.(name).lower = results_neg.(name).beta - ci * results_neg.(name).se;

    results_diff.(name).label = name;
    results_diff.(name).h     = res_diff.h;
    results_diff.(name).beta  = res_diff.irf;  
    results_diff.(name).se    = res_diff.se_irf;
    results_diff.(name).upper = results_diff.(name).beta + ci * results_diff.(name).se;
    results_diff.(name).lower = results_diff.(name).beta - ci * results_diff.(name).se;
end


%% plot results

plotTitles = strrep(endog_key, '_', ' ');

nPlots = numel(ynames);
nCols = ceil(sqrt(nPlots));
nRows = ceil(nPlots / nCols);

figure

for i = 1:nPlots
    name = varKeys{i};
    r_pos = results_pos.(name);   % shorthand
    r_neg = results_neg.(name);   % shorthand

    subplot(nRows, nCols, i);
    hold on
    
    % positive and negative bands
    fill([r_pos.h; flipud(r_pos.h)], ...
         [r_pos.upper; flipud(r_pos.lower)], ...
         heat_color, ...
         'EdgeColor', 'none', ...
         'FaceAlpha', 0.4);

    fill([r_neg.h; flipud(r_neg.h)], ...
     [r_neg.upper; flipud(r_neg.lower)], ...
     cold_color, ...
     'EdgeColor', 'none', ...
     'FaceAlpha', 0.4);
    
    % positive and negative point estimates
    p1 = plot(r_pos.h, r_pos.beta, 'Color', heat_color, 'LineWidth', 1.5);
    p2 = plot(r_neg.h, r_neg.beta, 'Color', cold_color, 'LineWidth', 1.5);
    
    yline(0, 'k--', 'LineWidth', 1);
    %xlabel('Horizon',     'FontSize', 12)
    %ylabel('Coefficient', 'FontSize', 12)
    title(varTitles(i), 'FontSize', 14, 'Interpreter', 'none')
    if i == length(ynames)
        legend([p1, p2], {'heat shock', 'cold shock'}, 'Location', 'best')
    end
    grid on
    box on
    hold off
end

plotFilename = strcat(fig_sign,'_both_signs','.png');
exportgraphics(gcf, fullfile(savepath, paperfig.spillover_sign, plotFilename), 'Resolution', 300);


% plot difference
figure

for i = 1:length(ynames)
    name = varKeys(i);
    r_diff = results_diff.(name);   % shorthand

    subplot(nRows, nCols, i);
    hold on
    
    % difference bands
    fill([r_diff.h; flipud(r_diff.h)], ...
         [r_diff.upper; flipud(r_diff.lower)], ...
         diff_color, ...
         'EdgeColor', 'none', ...
         'FaceAlpha', 0.4);
    % difference point estimates
    p1 = plot(r_diff.h, r_diff.beta, 'Color', diff_color, 'LineWidth', 1.5);
    
    yline(0, 'k--', 'LineWidth', 1);
    %xlabel('Horizon',     'FontSize', 12)
    %ylabel('Coefficient', 'FontSize', 12)
    title(varTitles(i), 'FontSize', 14, 'Interpreter', 'none')
    if i == length(ynames)
        legend(p1, {'difference between heat and cold shocks'}, 'Location', 'best')
    end
    grid on
    box on
    hold off
end

plotFilename = strcat(fig_sign,'.png');
exportgraphics(gcf, fullfile(savepath, paperfig.spillover_sign, plotFilename), 'Resolution', 300);


%% export results

for i = 1:length(ynames)
    name = endog_key{i};
    r_pos = results_pos.(name);
    r_neg = results_neg.(name);
    r_diff = results_diff.(name);

    nH = numel(r_pos.h)-1;

    % Column headers: V1, V2, ..., VnH (one per horizon)
    headerLabels = arrayfun(@(x) sprintf('V%d', x), 1:nH, 'UniformOutput', false);

    % Stack the three rows in the required order: lower, beta, upper
    dataMatrixPos = [r_pos.lower(1:nH).'; r_pos.beta(1:nH).'; r_pos.upper(1:nH).'];
    dataMatrixNeg = [r_neg.lower(1:nH).'; r_neg.beta(1:nH).'; r_neg.upper(1:nH).'];
    dataMatrixDiff = [r_diff.lower(1:nH).'; r_diff.beta(1:nH).'; r_diff.upper(1:nH).'];

    % Wrap in a table so writetable emits V1..VnH as the first row
    T_pos = array2table(dataMatrixPos, 'VariableNames', headerLabels);
    T_neg = array2table(dataMatrixNeg, 'VariableNames', headerLabels);
    T_diff = array2table(dataMatrixDiff, 'VariableNames', headerLabels);

    % Output filename mirroring your existing naming convention
    excelFilenamePos = strcat('output_', cc, shock_key, '_', name, '_spillover_effects_sign_pos',variant, '.xlsx');
    excelPathPos = fullfile(savepath, paperfig.spillover_sign, folderfig, excelFilenamePos);
    excelFilenameNeg = strcat('output_', cc, shock_key, '_', name, '_spillover_effects_sign_neg',variant, '.xlsx');
    excelPathNeg = fullfile(savepath, paperfig.spillover_sign, folderfig, excelFilenameNeg);
    excelFilenameDiff = strcat('output_', cc, shock_key, '_', name, '_spillover_effects_sign_diff',variant, '.xlsx');
    excelPathDiff = fullfile(savepath, paperfig.spillover_sign, folderfig, excelFilenameDiff);

    % Write to Excel: variable names form row 1, then lower / beta / upper
    writetable(T_pos, excelPathPos, 'Sheet', 'result', 'WriteVariableNames', true);
    writetable(T_neg, excelPathNeg, 'Sheet', 'result', 'WriteVariableNames', true);
    writetable(T_diff, excelPathDiff, 'Sheet', 'result', 'WriteVariableNames', true);

end