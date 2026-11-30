clc
clear all
close all

% Initialize the parallel pool
% parpool;

UseServer = 1;
modelingtype = 'VT'; %ST (for soft-stiff) VT (for visco-stiff) SV (for soft-visco)
% make configs
%Frequency 1 Hz

numCells = 6*6;                 % = 36
d = numCells;

% ==== Hamming-stratified sampling (exactly k ones) ====
numCells = 6*6;  d = numCells;
rng(1);  % reproducible

quota = 100;         % target per Hamming weight
B = [];              % will collect all binary rows

% Add extremes: k=0 and k=36 (one each)
B = [B; false(1,d)];   % all 0
B = [B; true(1,d) ];   % all 1

for k = 1:d-1
    maxk = nchoosek(d,k);
    m = min(quota, maxk);   % how many to take at this weight

    if maxk <= 5000
        % Enumerate all combos when it's small (e.g., k=1 (36), k=2 (630), k=34 (630), k=35 (36))
        combs = nchoosek(1:d, k);
        pick  = randperm(size(combs,1), m);
        rows  = false(m, d);
        for ii = 1:m
            rows(ii, combs(pick(ii), :)) = true;
        end
    else
        % Sample m unique combos without replacement (random draw)
        rows  = false(m, d);
        seen  = containers.Map('KeyType','char','ValueType','logical');
        cnt = 0;
        while cnt < m
            idx = randperm(d, k);
            row = false(1, d); row(idx) = true;
            key = char(row + '0');
            if ~isKey(seen, key)
                cnt = cnt + 1;
                rows(cnt, :) = row;
                seen(key) = true;
            end
        end
    end

    B = [B; rows]; %#ok<AGROW>
end

% Ensure uniqueness & stable order (defensive)
B = unique(B, 'rows', 'stable');

% Convert to your integer IDs to keep the rest of the code unchanged
SampledConfigs = bin2dec(char(B + '0'));
SampledConfigs = SampledConfigs(:);



% Iterate through sampled configurations
% figure
% hold on
% box on
for i = 1:numel(SampledConfigs)
    config=SampledConfigs(i);
    binaryStr = dec2bin(config, numCells); % Convert decimal to binary

    % Make inp
    Modeling(config, binaryStr, UseServer, modelingtype)

    % run abaqus input file and call a python code to extract moduli
    if UseServer
        a=system(['/var/DassaultSystemes/SIMULIA/Commands/abaqus job=',modelingtype,'Config',num2str(config),' input=/home/rkm41/DataTriangle_DigitalMetamaterial/', modelingtype, 'Config', num2str(config),'.inp int']);
        a=system(['/var/DassaultSystemes/SIMULIA/Commands/abaqus python /home/rkm41/DataTriangle_DigitalMetamaterial/ConfigRun.py ',num2str(config), ' ', modelingtype, ' ', num2str(UseServer)]);
    else
        a=system(['abaqus job=',modelingtype,'Config',num2str(config),' input=C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\', modelingtype, 'Config', num2str(config),'.inp int']);
        a=system(['abaqus python C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\ConfigRun.py ',num2str(config), ' ', modelingtype, ' ', num2str(UseServer)]);
    end

    %plot E vs E' for the configs
    if UseServer
        data_config = dlmread(['/home/rkm41/DataTriangle_DigitalMetamaterial/',modelingtype,'Config',num2str(config),'.txt'], '\t', 1, 0);
    else
        data_config = dlmread(['C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\',modelingtype,'Config',num2str(config),'.txt'], '\t', 1, 0);
    end
    
    Storage = data_config(end,2);
    Loss = data_config(end,3);
    freq = data_config(end,1);
    % 
    % plot(Loss/Storage, Storage./10^6, 'o', 'MarkerFaceColor', 'b', 'MarkerEdgeColor', 'none')
    
    % Save the variables to a .mat file
    filename = [modelingtype,'Config',num2str(config),'.mat'];
    configMatrix = reshape(binaryStr, 6, 6);
    parsave(filename, configMatrix, config, Loss, Storage, freq);

end
filename2 = [modelingtype,'SampledConfig.mat'];
save(filename2, 'SampledConfigs')
% xlabel('tan \delta')
% ylabel('E'' (MPa)')

% delete(gcp('nocreate'));

function parsave(filename, configMatrix, config, Loss, Storage, freq)
    save(filename, 'configMatrix','config','Loss','Storage','freq');
end