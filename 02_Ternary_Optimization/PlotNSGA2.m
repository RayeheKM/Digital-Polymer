clc
clear all
close all

% Eprim_Target = 500;
% tandelta_target = 0.2;
foldername = '250MPa04tandelta'; %  250MPa04tandelta   1000MPa01tandelta  250MPa06tandelta   100MPa02tandelta  200MPa08tandelta
% Load initial population (all individuals from generation 1)
initData = load(['C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\OptimizationData\', foldername, '\NSGA2_Population_1.mat']);
initialPops = [];
for i = 1:length(initData.pop)
    initialPops = [initialPops; [initData.pop(i).Cost(1), initData.pop(i).Cost(2)]];
end

% Load final Pareto front (generation 13)
finalData = load(['C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\OptimizationData\', foldername, '\NSGA2_Population_10.mat']);
finalPops = [];
for i = 1:size(finalData.F1, 1)
    finalPops = [finalPops; [finalData.F1(i).Cost(1), finalData.F1(i).Cost(2)]];
end

% Create main figure
fig = figure('Units', 'inches', 'Position', [3, 3, 4.2 , 3.8]);
hold on
box on

% Scatter plots
scatter(initialPops(:, 1), initialPops(:, 2), ...
    'o', 'MarkerFaceColor', [0.5 0.5 0.5], ...
    'MarkerEdgeColor', 'none', 'MarkerFaceAlpha', 0.4);
scatter(finalPops(:, 1), finalPops(:, 2), ...
    'o', 'MarkerFaceColor', 'r', ...
    'MarkerEdgeColor', 'none', 'MarkerFaceAlpha', 0.4);

% Labels and legend
legend('Initial', 'Pareto optimal', 'Location', 'northeast');
xlabel('|tan \delta - tan \delta_{Target}|/tan \delta_{Target}');
ylabel('|E'' - E''_{Target}|/E''_{target}');

switch foldername
    case '250MPa04tandelta'
        insetPos = [0.62, 0.5, 0.25, 0.25];
        xRange   = [0, 0.08];
        yRange   = [0, 0.1];
    
    case '1000MPa01tandelta'
        insetPos = [0.62, 0.2, 0.25, 0.25];
        xRange   = [0, 0.2];
        yRange   = [0, 0.2];

    case '250MPa06tandelta'
        insetPos = [0.62, 0.5, 0.25, 0.25];
        xRange   = [0, 0.04];
        yRange   = [0, 0.02];

    case '100MPa02tandelta'
        insetPos = [0.62, 0.5, 0.25, 0.25];
        xRange   = [0, 0.15];
        yRange   = [0, 0.07];
        
    case '200MPa08tandelta'
        insetPos = [0.62, 0.5, 0.25, 0.25];
        xRange   = [0, 0.1];
        yRange   = [0, 0.06];

    % add more cases here if you have other folders
    otherwise
        % fallback: small zoom around best (final) points
        allX = [initialPops(:,1); finalPops(:,1)];
        allY = [initialPops(:,2); finalPops(:,2)];
        xMin = min(allX); xMax = max(allX);
        yMin = min(allY); yMax = max(allY);

        insetPos = [0.62, 0.2, 0.25, 0.25];
        xRange   = [xMin, xMin + 0.3*(xMax-xMin)];
        yRange   = [yMin, yMin + 0.3*(yMax-yMin)];
end

%% ---------- DRAW BLUE RECTANGLE ON MAIN AXES ----------
rectangle('Position', [xRange(1), yRange(1), ...
                       diff(xRange), diff(yRange)], ...
          'EdgeColor', [0 0.2 1], ...     % blue rectangle
          'LineWidth', 0.7, ...
          'LineStyle', '-');

%% ---------- INSET PLOT ----------
insetAxes = axes('Position', insetPos);
box on
hold on

scatter(initialPops(:, 1), initialPops(:, 2), ...
    'o', 'MarkerFaceColor', [0.5 0.5 0.5], ...
    'MarkerEdgeColor', 'none', 'MarkerFaceAlpha', 0.4);
scatter(finalPops(:, 1), finalPops(:, 2), ...
    'o', 'MarkerFaceColor', 'r', ...
    'MarkerEdgeColor', 'none', 'MarkerFaceAlpha', 0.4);

xlim(xRange);
ylim(yRange);

