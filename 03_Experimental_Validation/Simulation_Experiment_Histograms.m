% 3d printed samples

clear all
close all
clc

% % Experimental and Simulation data_old
% E_exp_storage = [7.5, 2812.99, 12, 380, 560, 420, 110, 310, 620];
% E_exp_loss    = [8.4, 137.99, 13, 31, 63, 28, 20, 60, 65];
% tan_exp       = [1.14, 0.05, 1.08, 0.08, 0.11, 0.07, 0.18, 0.19, 0.10];

% Experimental and Simulation data NEW
%this one has the white as new experiment
E_exp_storage = [3.68, 2812.99, 14.22, 456.61, 627.97, 460.33, 120.95, 112.95, 677.10];
E_exp_loss    = [5.75, 137.99, 18.47, 37.25, 74.82, 28.69, 26.20, 78.94, 66.69];
tan_exp       = [1.56, 0.05, 1.30, 0.08, 0.12, 0.06, 0.22, 0.70, 0.10];

% % This one has the white as what we used in simulations
% E_exp_storage = [7.5, 2812.99, 14.22, 456.61, 627.97, 460.33, 120.95, 112.95, 677.10];
% E_exp_loss    = [8.4, 137.99, 18.47, 37.25, 74.82, 28.69, 26.20, 78.94, 66.69];
% tan_exp       = [1.14, 0.05, 1.30, 0.08, 0.12, 0.06, 0.22, 0.70, 0.10];


% no fillet
% E_sim_storage = [7.42, 2806.72, 20.90, 517.95, 490.09, 486.81, 146.87, 234.80, 374.54];
% E_sim_loss    = [8.27, 139.44, 20.66, 48.06, 104.50, 31.68, 27.14, 136.63, 98.61];
% tan_sim       = [1.12, 0.05, 0.99, 0.09, 0.21, 0.07, 0.18, 0.58, 0.26];

% with fillet
E_sim_storage = [7.42, 2806.72, 22.75, 555.71, 587.27, 486.81, 148.83, 683.81, 665.47];
E_sim_loss    = [8.28, 139.44, 22.35, 56.88, 121.04, 31.68, 28.02, 111.43, 91.70];
tan_sim       = [1.12, 0.05, 0.98, 0.10, 0.21, 0.07, 0.19, 0.16, 0.14];


config = 1:(length(E_exp_storage)-2);


barColors = [0 0.45 0.74; 0.85 0.33 0.10];   % blue / orange
edgeColors = [0 0.35 0.60; 0.65 0.25 0.05];  % slightly darker versions

% ---- Storage Modulus ----
fig1 = figure('Units','centimeters','Position',[2 2 7.5 6.1]);
bar(config, [E_exp_storage(3:end)', E_sim_storage(3:end)'], 'grouped')
% ylim([-20,3200])
b1(1).FaceColor = barColors(1,:);
b1(2).FaceColor = barColors(2,:);
b1(1).EdgeColor = edgeColors(1,:);
b1(2).EdgeColor = edgeColors(2,:);
b1(1).LineWidth = 0.8;
b1(2).LineWidth = 0.8;
set(gca,'YScale', 'log', 'FontName','Times','FontSize',10)
xlabel('Configuration Number')
ylabel('Storage Modulus E′ (MPa)')
legend({'Exp.', 'Sim.'}, 'Location','northeast', 'Orientation','horizontal');
ylim([0.1,3100])
exportgraphics(fig1, 'Exp3dHisto1.pdf', 'ContentType', 'vector')

% grid on



% ---- tan delta ----
fig2 = figure('Units','centimeters','Position',[2 2 7.5 6.1]);
bar(config, [tan_exp(3:end)', tan_sim(3:end)'], 'grouped')
b1(1).FaceColor = barColors(1,:);
b1(2).FaceColor = barColors(2,:);
b1(1).EdgeColor = edgeColors(1,:);
b1(2).EdgeColor = edgeColors(2,:);
b1(1).LineWidth = 0.8;
b1(2).LineWidth = 0.8;
set(gca, 'FontName','Times','FontSize',10)
xlabel('Configuration Number')
ylabel('tan δ')
legend({'Exp.', 'Sim.'}, 'Location','northeast', 'Orientation','horizontal');

exportgraphics(fig2, 'Exp3dHisto2.pdf', 'ContentType', 'vector')


% grid on

% % ---- Loss Modulus ----
% fig3 = figure('Units','centimeters','Position',[2 2 7.5 6]);
% bar(config, [E_exp_loss(:), E_sim_loss(:)], 'grouped')
% b1(1).FaceColor = barColors(1,:);
% b1(2).FaceColor = barColors(2,:);
% b1(1).EdgeColor = edgeColors(1,:);
% b1(2).EdgeColor = edgeColors(2,:);
% b1(1).LineWidth = 0.8;
% b1(2).LineWidth = 0.8;
% set(gca,'YScale', 'log', 'FontName','Times','FontSize',10)
% xlabel('Configuration Number')
% ylabel('Loss Modulus E″ (MPa)')
% legend({'Exp.', 'Sim.'}, 'Location','northeast', 'Orientation','horizontal');
% 
% % grid on
% ylim([-20,200])