% =========================================================================
% Estimating IRFs using local projections with identified shock
% =========================================================================

% Replication of "The Global Effects of Climateflation"
% Main figures
% Figures 6, 8

% Erik Andres-Escayola
% =========================================================================

%% housekeeping
clc 
clear 
close all

% paths
tmp = matlab.desktop.editor.getActive;  
cwd = fileparts(tmp.Filename);
datapath = fullfile(cwd, 'data');
savepath = fullfile(cwd, 'Results');

addpath(fullfile(cwd, 'functions'));
addpath(fullfile(cwd, 'subroutines'));
addpath(datapath);
addpath(savepath);


%% load country dataset
filename = 'data_macro_wide_spillover_extensions';
table = readtable(fullfile(datapath, strcat(filename,'.xlsx')));
table = table(:,2:end);  % delete first colum with different date format

% convert dates into datetime
table.date = datetime(table.date, 'InputFormat', 'yyyy-MM-dd');

% create a structure to store the results
df = struct();
df.dates = table.date; 
df.varname = table.Properties.VariableNames(2:end); % excluding date column
df.data = table2array(table(:, 2:end));  % excluding date column

% set configuration 
cmdgroup = ["_agri", "_food"];

paperfig = struct( ...
    "spillover_sign",  "Figure6", ...
    "spillover_state", "Figure8");

% loop over commodity groups
tTotal = tic;
for cmdtype = cmdgroup

% variable specs
cc = 'USA_';
suffix = '_ctot';
variant = ''; 

folderfig = erase(cmdtype, "_");
if folderfig == "agri"
    fig_sign = "Figure6a";
    fig_state = "Figure8a";
elseif folderfig == "food"
    fig_sign = "Figure6b";
    fig_state = "Figure8b";
end

int_prices = [strcat("m", cmdtype)];  % strcat("m_gdp", cmdtype), 
dom_prices = ["hcpi", "fcpi", "ecpi", "ccpi", "ppi", "mpi", "ppi_consumer", "ppi_investment", "ppi_intermed", "ppi_manuf", "hcpi_infexpcf", "ppi_infexpcf"];
%demand_quantity =  ["pce", "pce_goods", "pce_nondurable_goods", "pce_food", "pce_exfoodenergy", "retail_vol", "retail_food"];

endog_key = [int_prices, dom_prices];  % demand_quantity

neigh_shocks = ["tempshock_CAN", "tempshock_MEX"];
dom_shocks = ["tas_shock_coinc"];

exog_cc = ["reer", "ind_prod", "policy_rate", neigh_shocks, dom_shocks]; 
exog_gl = ["Energy", "IGREA", "MSCI", "NFCI", "TPU", "GSCPI", "EPU", "GPR", "CPU"];
exog_key = [exog_cc, exog_gl];

contemp_key = ["ttrend", neigh_shocks, dom_shocks];

shock_key = [strcat("tas_shock_coinc_cmdexport_aggexown_noneigh", cmdtype)];

state_key = [strcat("spei_state_12m_cmdexport_aggexown_noneigh", cmdtype)];  % SPEI time scales: 1m, 3m, 6m, 12m

% identifiers
endogidx = find(ismember(df.varname, strcat(cc,endog_key,suffix)));
shockidx = find(ismember(df.varname, strcat(cc,shock_key,suffix)));
exogidx = find(ismember(df.varname, [strcat(cc,setdiff(exog_key, [exog_gl, neigh_shocks]),suffix), strcat(cc,[exog_gl, neigh_shocks])]));
contempidx = find(ismember(df.varname, [strcat(cc,setdiff(contemp_key, ["ttrend", neigh_shocks]),suffix), strcat(cc,['ttrend', neigh_shocks])]));
stateidx = find(ismember(df.varname, strcat(cc,state_key,suffix)));

% subsetting
y = df.data(:, endogidx);  % endogenous variable
S = df.data(:, shockidx);  % shock variable
X = df.data(:, exogidx);  % exogenous/controls variables
v = df.data(:, contempidx);  % contemporaneous variable
Z = df.data(:, stateidx);  % state variable

all = df.data(:, [endogidx, exogidx, shockidx, stateidx]);  % counterfactidx, stateidx
allNames = df.varname([endogidx, exogidx, shockidx, stateidx]);  % counterfactidx, stateidx

% check model vars
[nObs, nSeries] = size(all);

nCols = ceil(sqrt(nSeries));
nRows = ceil(nSeries / nCols);

figure;

for i = 1:nSeries
    subplot(nRows, nCols, i);
    plot(all(:, i), 'LineWidth', 1.2, 'Color', 'k');
    title([allNames(i)]);
    grid on;
end
sgtitle('Model variables')


% standardize shock
S = S ./ std(S);

% lp specs
H       = 48;
hStart  = 0;
lpMode  = "cum";
seType  = "hac";
c       = 1;
p       = 6;  % lags
ci      = 1.645;  % 90% = 1.645, 68% = 1

base_color = [0	0.219607843	0.6];
heat_color = [1	0 0.4];
cold_color = [0	0.694117647	0.917647059];
diff_color = [0.439216	0.188235	0.627451];
strat_color = [0.839215686	0	0.576470588];

% specs for plots
varKeys = [ ...
    strcat("m", cmdtype), ...   
    "mpi", ...
    "ppi_infexpcf", ...
    "ppi_intermed", ...
    "ppi_investment", ...
    "ppi_consumer", ...
    "ppi_manuf", ...
    "ppi", ...
    "hcpi_infexpcf", ...
    "ccpi", ...
    "ecpi", ...
    "fcpi", ...
    "hcpi" ...
    ];

varTitles = [ ...
    strcat("comm", cmdtype), ... 
    "import_price", ...
    "ppi_expect", ...
    "ppi_intermed_goods", ...
    "ppi_invest_goods", ...
    "ppi_consum_goods", ...
    "ppi_manufact_prods", ...
    "ppi_total", ...
    "headline_cpi_expect", ...
    "core_cpi", ...
    "energy_cpi", ...
    "food_cpi", ...
    "headline_cpi" ...
    ];

nPlots = numel(varKeys);


% run extended local projections

% sign lp
fprintf("Running local_proj_spillover_sign for cmdtype = %s\n", cmdtype);
local_proj_spillover_sign

% stratification lp (KBO)
fprintf("Running local_proj_spillover_stratification for cmdtype = %s\n", cmdtype);
local_proj_spillover_stratification

end

total_sec = toc(tTotal);
fprintf("\nTotal elapsed time: %.2f sec (%.2f min)\n", total_sec, total_sec / 60);


