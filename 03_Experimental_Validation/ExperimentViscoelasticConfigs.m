clc
clear all
close all

SampledConfigs =1:5;
Storage =zeros(numel(SampledConfigs),1);
configLabels = {'A', 'B', 'C', 'D', 'E'};
%% to make inp and run simulation samples
% for i = 1:numel(SampledConfigs)
%     confignumber=SampledConfigs(i);
% 
%     % Make inp
%     % Experiment_ViscoelsaticModel(confignumber);
%     Updated_Experiment_ViscoelsaticModel(confignumber);
% 
%     % run abaqus input file and call a python code to extract moduli
%     a=system(['abaqus job=','config',num2str(confignumber),' input=C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\config', num2str(confignumber),'.inp int']);
%     a=system(['abaqus python C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\ViscoelasticHomogenization.py ',num2str(confignumber)]);
% 
%     data_config = dlmread(['C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\config',num2str(confignumber),'.txt'], '\t', 1, 0);
% 
%     Storage (i) = data_config(end,2);
%     Loss (i) = data_config(end,3);
%     freq (i) = data_config(end,1);
%     tandelta (i) = data_config(end,3)/data_config(end,2);
% 
% end

% experiment = [  0	1751.295	0.043003694
%                 1	1732.511875	0.062374794
%                 2	1667.143125	0.077492356
%                 3	1650.2075	0.0926928
%                 4	1421.533125	0.139684
%                 5	1208.93875	0.168955563];

experiment = [  2	1667.143125	0.077492356
                1	1732.511875	0.062374794
                3	1650.2075	0.0926928
                4	1421.533125	0.139684
                5	1208.93875	0.168955563];

%Simiulation results
ConfiNumbersforSimulation = [2, 1, 3, 4, 5];
Storage = [2.469699500352176e9, 2.641221679824711e9, 2.397516285530989e9, 2.009639169552269e9, 1.820712965205300e9];
Loss = [1.646237096274338e8, 1.531498438113021e8, 1.783854755846595e8, 2.332736636436353e8, 2.375088045442198e8];
freq = [1, 1, 1, 1, 1];
tandelta = [0.066657384675325, 0.057984471724261, 0.074404281072548, 0.116077387014509, 0.130448241476349];


% yyaxis left;
% plot(SampledConfigs, Storage./Storage(3), 'LineWidth', 2)
% hold on
% plot(experiment(:,1), experiment(:,2)./experiment(3,2));
% ylabel('Normalized Storage Modulus');
% yyaxis right;
% plot(SampledConfigs, tandelta./tandelta(3), 'LineWidth', 2);
% hold on
% plot(experiment(:,1), experiment(:,3)./experiment(3,3));
% legend('Simulation', 'Experiment','Simulation', 'Experiment', 'Location','best')
% ylabel('Normalized tan \delta');
% xlabel('Configuration Number');
% 
% figure
% yyaxis left;
% plot(SampledConfigs, Storage./10^6, 'LineWidth', 2)
% hold on
% plot(experiment(:,1), experiment(:,2));
% ylabel('Storage Modulus (MPa)');
% yyaxis right;
% plot(SampledConfigs, tandelta, 'LineWidth', 2);
% hold on
% plot(experiment(:,1), experiment(:,3));
% legend('Simulation', 'Experiment','Simulation', 'Experiment', 'Location','best')
% ylabel('tan \delta');
% xlabel('Configuration Number');

% ==== Normalized Storage Modulus ====
fig1 = figure('Units','centimeters','Position',[2 2 7.5 6]);

barColors = [0 0.45 0.74; 0.85 0.33 0.10];   % blue / orange
edgeColors = [0 0.35 0.60; 0.65 0.25 0.05];  % slightly darker versions

b1 = bar(SampledConfigs(:), ...
    [experiment(:,2)./experiment(1,2), Storage(:)./Storage(1)], ...
    'grouped');

b1(1).FaceColor = barColors(1,:);
b1(2).FaceColor = barColors(2,:);
b1(1).EdgeColor = edgeColors(1,:);
b1(2).EdgeColor = edgeColors(2,:);
b1(1).LineWidth = 0.8;
b1(2).LineWidth = 0.8;

set(gca,'FontName','Times','FontSize',10)
set(gca, 'XTick', SampledConfigs, 'XTickLabel', configLabels) % Set letters here
xlabel('Configuration')
ylabel('Normalized Storage Modulus')
legend('Exp.', 'Sim.', 'Location','northeast')
exportgraphics(fig1, 'ExpHistoA.pdf', 'ContentType', 'vector')
% ==== Normalized tan δ ====
fig2 = figure('Units','centimeters','Position',[2 2 7.5 6]);

b2 = bar(SampledConfigs(:), ...
    [experiment(:,3)./experiment(1,3), tandelta(:)./tandelta(1)], ...
    'grouped');

b1(1).FaceColor = barColors(1,:);
b1(2).FaceColor = barColors(2,:);
b1(1).EdgeColor = edgeColors(1,:);
b1(2).EdgeColor = edgeColors(2,:);
b1(1).LineWidth = 0.8;
b1(2).LineWidth = 0.8;

set(gca,'FontName','Times','FontSize',10)
set(gca, 'XTick', SampledConfigs, 'XTickLabel', configLabels) % Set letters here
xlabel('Configuration')
ylabel('Normalized tan \delta')
legend('Exp.', 'Sim.', 'Location','northwest')

exportgraphics(fig2, 'ExpHistoB.pdf', 'ContentType', 'vector')
