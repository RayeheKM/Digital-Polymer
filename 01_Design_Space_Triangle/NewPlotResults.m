% This code plots digibananas together in a figure or separately
clc
clear all
close all

% Define the directory where your files are located
% directory = 'C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Data\';
directory = 'C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\NewData\NewDigitalMetamaterial5\';

% List of specific full filenames to highlight

%%No highlight
% highlightedConfigs = {};
%%Special ones
% highlightedConfigs = {'STConfig42374658999.mat', 'STConfig16022642904.mat', 'STConfig51258193767.mat', 'VTConfig59856713663.mat', 'VTConfig572813248.mat', 'VTConfig51047284253.mat', 'SVConfig68298050553.mat', 'SVConfig33753611762.mat', 'SVConfig46138150916.mat'};
%50 percent
highlightedConfigs = {'STConfig22906492245.mat', 'STConfig67662254016.mat', 'VTConfig22906492245.mat', 'VTConfig67662254016.mat', 'SVConfig22906492245.mat', 'SVConfig67662254016.mat'};


% I beilieve these are too old
%%Special configurations
% highlightedConfigs = {'STConfig68719476543.mat', 'STConfig68718906357.mat', 'STConfig9064511.mat', 'STConfig398270255.mat', 'STConfig996551204.mat', 'VTConfig68719476653.mat', 'VTConfig68702110451.mat', 'VTConfig704497.mat', 'VTConfig67624268583.mat', 'VTConfig9541.mat', 'SVConfig9541.mat', 'SVConfig67613268805.mat', 'SVConfig77587944.mat', 'SVConfig68618009851.mat', 'SVConfig68719476635.mat'};


%%No highlight
% highlightedConfigs = {};

%%50 percent highlight
% highlightedConfigs = {'STConfig57471703838.mat', 'STConfig245231679.mat', 'SVConfig29321091522.mat', 'SVConfig15576593569.mat', 'VTConfig49190537664.mat', 'VTConfig48413562073.mat'};

%Highlight tracking
% highlightedConfigs = {'STConfig245231679.mat', 'SVConfig245231679.mat', 'VTConfig68474245056.mat'};

% Initialize figure
fig = figure;
set(fig, 'Units', 'inches', 'Position', [1, 1, 4, 3.5]);           % width x height (landscape)
set(fig, 'PaperUnits', 'inches', 'PaperSize', [4, 3.5]);           % for saving/exporting
set(fig, 'PaperPosition', [0, 0, 4, 3.5]);                         % print area
hold on;
box on;

% --- Set global font to Times New Roman, size 10 ---
set(gca, 'FontName', 'Times New Roman', 'FontSize', 12);
set(findall(fig, '-property', 'FontName'), 'FontName', 'Times New Roman');
set(findall(fig, '-property', 'FontSize'), 'FontSize', 12);

% Initialize empty arrays for plots
STPlot = [];
SVPlot = [];
VTPlot = [];

% Modeling types
modelingTypes = {'ST', 'SV', 'VT'};
% modelingTypes = {'VT'};

% Loop through each modeling type
for m = 1:numel(modelingTypes)
    modelingtype = modelingTypes{m};
    
    % Get a list of files matching the pattern
    filePattern = fullfile(directory, [modelingtype, 'Config*.mat']);
    fileList = dir(filePattern);

    % Define face and edge colors based on type
    if strcmp(modelingtype, 'ST')
        faceColor      = [0.60,  0.475, 0.60];
        edgeColor      = [0.420, 0.3325, 0.420];
        highlightColor = min(1, faceColor * 1.3);  % Lightened face color

    elseif strcmp(modelingtype, 'SV')
        faceColor      = [0.825, 0.575, 0.40];
        edgeColor      = [0.5775, 0.4025, 0.280];
        highlightColor = min(1, faceColor * 1.3);

    elseif strcmp(modelingtype, 'VT')
        faceColor      = [0.625, 0.650, 0.60];
        edgeColor      = [0.4375, 0.455, 0.420];
        highlightColor = min(1, faceColor * 1.3);
    end

    % Loop through each file and plot its data
    % First: Plot ALL points normally
    for i = 1:length(fileList)
        filename = fileList(i).name;
        fullpath = fullfile(directory, filename);
        Config = load(fullpath);

        x = Config.Loss / Config.Storage;
        y = Config.Storage / 1e6;

        % Plot all points with default face and edge
        h = plot(x, y, 'o', ...
            'MarkerFaceColor', faceColor, ...
            'MarkerEdgeColor', edgeColor, ...
            'MarkerSize', 6);

        % Store handle for legend
        if strcmp(modelingtype, 'ST')
            STPlot = [STPlot; h];
        elseif strcmp(modelingtype, 'SV')
            SVPlot = [SVPlot; h];
        elseif strcmp(modelingtype, 'VT')
            VTPlot = [VTPlot; h];
        end
    end

    % Then: Re-plot highlighted ones on top
    if ~isempty(highlightedConfigs)
        for i = 1:length(highlightedConfigs)
            filename = highlightedConfigs{i};

            % Only proceed if this config matches the current modeling type
            if startsWith(filename, modelingtype)
                fullpath = fullfile(directory, filename);
                if isfile(fullpath)
                    Config = load(fullpath);

                    x = Config.Loss / Config.Storage;
                    y = Config.Storage / 1e6;

                    plot(x, y, 'o', ...
                        'MarkerFaceColor', highlightColor, ...
                        'MarkerEdgeColor', edgeColor, ...
                        'MarkerSize', 7, ...
                        'LineWidth', 1.5);
                end
            end
        end
    end
end

% Add labels and legend
xlabel('tan \delta')
ylabel('E'' (MPa)')

% %Temperature change points for path 1 and 2
% plot(0.060094, 187.1619, 'o', 'MarkerFaceColor', [0.6 0.8 0.6], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1); %30, 80
% plot(0.088595, 187.5006, 'o', 'MarkerFaceColor', [0.6 0.8 0.6], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1); % 30, 75
% plot(0.12896, 192.8191, 'o', 'MarkerFaceColor', [0.6 0.8 0.6], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1); % 30, 70
% plot(0.27885, 212.6715, 'o', 'MarkerFaceColor', [0.6 0.8 0.6], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1); %30, 65
% plot(0.52664, 293.942, 'o', 'MarkerFaceColor', [0.6 0.8 0.6], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1); %30, 60
% plot(0.57967, 645.4575, 'o', 'MarkerFaceColor', [0.6 0.8 0.6], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1); % 30, 55
% plot(0.064361, 183.86, 'o', 'MarkerFaceColor', [0.6 0.8 0.6], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1); %35, 80
% plot(0.084184, 178.105, 'o', 'MarkerFaceColor', [0.6 0.8 0.6], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1); %40, 80
% plot(0.13446, 155.4846, 'o', 'MarkerFaceColor', [0.6 0.8 0.6], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1); %45, 80
% plot(0.22748, 121.0509, 'o', 'MarkerFaceColor', [0.6 0.8 0.6], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1); %50, 80
% plot(0.3731, 76.9241, 'o', 'MarkerFaceColor', [0.6 0.8 0.6], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1); %55, 80

% %points for the empty space
% plot(0.6, 250, 'x', 'MarkerFaceColor', [0.75 0.75 0.75], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1);  %used one

% % points for the optimization
% plot(0.8, 200, 'x', 'MarkerFaceColor', [0.75 0.75 0.75], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1);
% plot(0.4, 250, 'x', 'MarkerFaceColor', [0.75 0.75 0.75], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1);
% plot(0.2, 100, 'x', 'MarkerFaceColor', [0.75 0.75 0.75], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1);
% plot(0.1, 1000, 'x', 'MarkerFaceColor', [0.75 0.75 0.75], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1);

%old ones
% plot(0.23, 747.12, 'x', 'MarkerFaceColor', [0.75 0.75 0.75], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1);
% plot(0.51, 356.99,  'x', 'MarkerFaceColor', [0.75 0.75 0.75], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'LineWidth', 1);


set(gca, 'XScale', 'linear', 'YScale', 'log')

if numel(modelingTypes) == 1
    % Single modeling type: use its specific window
    switch modelingTypes{1}
        case 'ST'
            ylim([20, 3500])
            xlim([0.048, 0.09])

        case 'SV'
            ylim([27, 180])
            xlim([0.05, 1.1])

        case 'VT'
            ylim([99, 2900])
            xlim([0, 1.1])
    end
else
    % Multiple types plotted together → use "for all"
    ylim([20, 3500])
    xlim([0, 1.1])
end


copygraphics(fig, "ContentType", "vector");

% legend([STPlot(1), SVPlot(1), VTPlot(1)], ...
%        'Soft-Stiff', 'Soft-Viscoelastic', 'Viscoelastic-Stiff');
