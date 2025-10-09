function PlotMasterCurve_3DPrint()
% Reads master curve data and shift factors for materials, shifts the frequency data
% to a target temperature, and writes viscoelastic material properties to a text file
% in Abaqus input format. Output is in MPa for moduli, Hz for frequency.
clc
clear all
% close all

% --- User Input: File Locations and Parameters ---
materials(1).name = 'VeroCyan';
materials(1).mastercurve_file = 'C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\VeroCyan (5) master curve 80C.txt';
materials(1).shiftfactor_file = 'C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\VeroCyan (5) shift factors 80C.txt';
materials(1).source_temp_C = 80;
materials(1).target_temp_C = 25;
materials(1).density = 1;   % g/cm^3 for VeroCyan, adjust as needed (MPa units: 1 g/cm³ = 1000 kg/m³, but Abaqus expects density in SI)
materials(1).poisson = 0.38;

materials(2).name = 'Agilus30';
materials(2).mastercurve_file = 'C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\agilus30 (8) master curve 20C.txt';
materials(2).shiftfactor_file = 'C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\agilus30 (8) shift factors 20C.txt';
materials(2).source_temp_C = 20;
materials(2).target_temp_C = 25;
materials(2).density = 1;   % g/cm^3 for Agilus30, adjust as needed
materials(2).poisson = 0.47;


for m = 1:length(materials)
    mat = materials(m);

    % -- Load Master Curve Data --
    data = dlmread(mat.mastercurve_file);
    data = sortrows(data, 1);
    freq = data(:,1);          % Hz
    storage = data(:,2);       % Pa
    loss = data(:,3);          % Pa

    % Convert storage and loss to MPa
    storage = storage / 1e6;   % MPa
    loss = loss / 1e6;         % MPa

    % -- Load Shift Factors --
    % File format: Each row: Temp(C)  ShiftFactor
    shiftData = dlmread(mat.shiftfactor_file);
    T_shift = shiftData(:,1); % Celsius
    a_T = shiftData(:,2);

    % -- Determine Shift Factor for Target Temperature (in C) --
    shift = interp1(T_shift, a_T, mat.target_temp_C, 'pchip', 'extrap');
% 
%     % -- Shift Frequencies --
%     freq_shifted = freq .* shift;
% 
%     % -- Sort by shifted frequency --
%     [freq_shifted, sortIdx] = sort(freq_shifted, 'ascend');
%     storage = storage(sortIdx);
%     loss = loss(sortIdx);
% 
%     % -- Estimate Long-Term Young's Modulus at lowest freq --
%     Young = storage(1); % Storage modulus at lowest shifted frequency (MPa)
% 
%     % -- Prepare Viscoelastic Table (Freq, Storage, Loss) --
%     ViscoelasticTable = [freq_shifted, storage, loss];

    targetFrequency = 1; % Hz

    freq_shifted = log10(freq) - log10(shift);
    freq_shifted = 10.^freq_shifted;

    storage_shifted = storage;
    loss_shifted    = loss;

    [freq_shifted, sidx] = sort(freq_shifted, 'ascend');
    storage_shifted = storage_shifted(sidx);
    loss_shifted    = loss_shifted(sidx);

    figure; 
    loglog(freq_shifted, storage_shifted, 'o-', 'LineWidth', 1.5, 'MarkerSize', 5); hold on;
    loglog(freq_shifted, loss_shifted,    's-', 'LineWidth', 1.5, 'MarkerSize', 5);
    grid on; box on;
    xline(targetFrequency, '--', 'Color', [0 0.5 0], 'LineWidth', 1.5);
    xlabel('Frequency (Hz)');
    ylabel('Modulus');
    legend({'Storage E''', 'Loss E'''}, 'Location', 'best');

    

end

end