% This functions find the configuration number (from th elibrary)that has the properties we
% mention. It helps finding the configuration of a point in the triangle
% plot

clc
clear all
close all

% Define the directory where your files are located
% directory = 'C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Data\';
directory = 'C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\NewData\NewDigitalMetamaterial5';


% Size of the model
Size = 6*6;
%%
% Modeling types

modelingTypes = {'ST'}; %S = Soft, T = Stiff
% tolerance1 = 0.01; %This is used for temperature check data which was STConfig996554607
% tolerance2 = 0.00001;
% Data = [0.07443, 232.325];
tolerance1 = 0.01;
tolerance2 = 0.000001;
Data=[0.0722819, 182.381];   %tan delta, Storage (MPa)
% Data=[0.0624518, 512.535; 0.0624397, 220.396; 0.0746897, 228.781];   %tan delta, Storage (MPa)
for i=1:size(Data,1)
    targetData = Data(i,:);
    PlotConfigurations(directory, Size, modelingTypes, targetData, tolerance1, tolerance2)
end
%%

modelingTypes = {'VT'}; %Viscoelastic- STiff
tolerance1 = 0.01;
tolerance2 = 0.00001;
Data=[0.313163, 1298.84; 0.309879, 692.237; 0.619511, 691.093];  %tan delta, Storage (MPa)
for i=1:size(Data,1)
    targetData = Data(i,:);
    PlotConfigurations(directory, Size, modelingTypes, targetData, tolerance1, tolerance2)
end
%%

modelingTypes = {'VT'}; %Viscoelastic- STiff
tolerance1 = 0.01;
tolerance2 = 0.00001;
Data=[0.294047, 895.248];  %tan delta, Storage (MPa)
for i=1:size(Data,1)
    targetData = Data(i,:);
    PlotConfigurations(directory, Size, modelingTypes, targetData, tolerance1, tolerance2)
end