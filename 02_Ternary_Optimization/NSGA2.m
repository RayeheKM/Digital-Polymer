clc;
clear;
close all;

% Initialize the parallel pool
parpool;

%% Problem Definition

UseServer = 1;  % 1 or 0
modelingtype = 'SVT'; %ST (for soft-stiff) VT (for visco-stiff) SV (for soft-visco) SVT (Soft-visco-stiff)

TargetDelta = 0.2;
TargetStorage = 100; %MPa

nVar=36;             % Number of Decision Variables

if UseServer
    output_folder = '/home/rkm41';
else
    output_folder = 'C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes';
end

%% NSGA-II Parameters

MaxIt=10;      % Maximum Number of Iterations

nPop=100;        % Population Size

pCrossover=0.7;                         % Crossover Percentage
nCrossover=2*round(pCrossover*nPop/2);  % Number of Parnets (Offsprings)

pMutation=0.4;                          % Mutation Percentage
nMutation=round(pMutation*nPop);        % Number of Mutants
mu=0.02;                                % Mutation Rate

pNeighbor=0.4;                          % Mutation Percentage
nNeighbor=round(pNeighbor*nPop);        % Number of Mutants


%% Initialization

empty_individual.Position=[];
empty_individual.Loss=[];
empty_individual.Storage=[];
empty_individual.Delta=[];
empty_individual.freq=[];
empty_individual.Cost=[];
empty_individual.Rank=[];
empty_individual.DominationSet=[];
empty_individual.DominatedCount=[];
empty_individual.CrowdingDistance=[];

pop=repmat(empty_individual,nPop,1);

parfor i=1:nPop
    
    pop(i).Position= randi([0, 2], 1, 36);  % 1x36 array of 0s, 1s, and 2s

    % Convert to character array (string of digits)
    ternaryStr = char('0' + pop(i).Position);  % same as your binary logic
    ternaryStr = ternaryStr(:)';             % make row vector
    config = base2dec(ternaryStr, 3);        % convert ternary string to integer

    % Make inp
    Modeling_SVT(config, ternaryStr, UseServer, modelingtype)

    % run abaqus input file and call a python code to extract moduli
    if UseServer
        a=system(['/var/DassaultSystemes/SIMULIA/Commands/abaqus job=',modelingtype,'Config',sprintf('%d', config),' input=/home/rkm41/DigitalMetamaterial/', modelingtype, 'Config', sprintf('%d', config),'.inp interactive ask_delete=OFF']);
        a=system(['/var/DassaultSystemes/SIMULIA/Commands/abaqus python /home/rkm41/DigitalMetamaterial/ConfigRun.py ',sprintf('%d', config), ' ', modelingtype, ' ', num2str(UseServer)]);
    else
        a=system(['abaqus job=',modelingtype,'Config',sprintf('%d', config),' input=C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\', modelingtype, 'Config', sprintf('%d', config),'.inp interactive ask_delete=OFF']);
        a=system(['abaqus python C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\ConfigRun.py ',sprintf('%d', config), ' ', modelingtype, ' ', num2str(UseServer)]);
    end

    %E vs E' for the configs
    if UseServer
        data_config = dlmread(['/home/rkm41/DigitalMetamaterial/',modelingtype,'Config',sprintf('%d', config),'.txt'], '\t', 1, 0);
    else
        data_config = dlmread(['C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\',modelingtype,'Config',sprintf('%d', config),'.txt'], '\t', 1, 0);
    end
    
    Storage = data_config(end,2);
    Loss = data_config(end,3);
    freq = data_config(end,1);

    pop(i).Loss=Loss;
    pop(i).Storage=Storage/1e6; %MPa
    pop(i).freq=freq;
    pop(i).Delta=Loss/Storage;

    pop(i).Cost=[abs(Loss/Storage-TargetDelta)/TargetDelta, abs(Storage/1e6-TargetStorage)/TargetStorage];  % tan delta, Storage (MPa)
    
end

% Non-Dominated Sorting
[pop, F]=NonDominatedSorting(pop);

% Calculate Crowding Distance
pop=CalcCrowdingDistance(pop,F);

% Sort Population
[pop, F]=SortPopulation(pop);


%% NSGA-II Main Loop

for it=1:MaxIt
    
    % Crossover
    popc1 = repmat(empty_individual, nCrossover/2, 1);  % Initialize popc1 with length nc/2
    popc2 = repmat(empty_individual, nCrossover/2, 1);  % Initialize popc2 with length nc/2

    parfor k=1:nCrossover/2
        
        i1=randi([1 nPop]);
        p1=pop(i1);
        
        i2=randi([1 nPop]);
        p2=pop(i2);

        [popc1(k).Position, popc2(k).Position]=Crossover(p1.Position,p2.Position);

        % Convert to character array (string of digits)
        ternaryStr = char('0' + popc1(k).Position);  % same as your binary logic
        ternaryStr = ternaryStr(:)';             % make row vector
        config = base2dec(ternaryStr, 3);        % convert ternary string to integer

        % Make inp
        Modeling_SVT(config, ternaryStr, UseServer, modelingtype)

        % run abaqus input file and call a python code to extract moduli
        if UseServer
            a=system(['/var/DassaultSystemes/SIMULIA/Commands/abaqus job=',modelingtype,'Config',sprintf('%d', config),' input=/home/rkm41/DigitalMetamaterial/', modelingtype, 'Config', sprintf('%d', config),'.inp interactive ask_delete=OFF']);
            a=system(['/var/DassaultSystemes/SIMULIA/Commands/abaqus python /home/rkm41/DigitalMetamaterial/ConfigRun.py ',sprintf('%d', config), ' ', modelingtype, ' ', num2str(UseServer)]);
        else
            a=system(['abaqus job=',modelingtype,'Config',sprintf('%d', config),' input=C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\', modelingtype, 'Config', sprintf('%d', config),'.inp interactive ask_delete=OFF']);
            a=system(['abaqus python C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\ConfigRun.py ',sprintf('%d', config), ' ', modelingtype, ' ', num2str(UseServer)]);
        end

        %E vs E' for the configs
        if UseServer
            data_config = dlmread(['/home/rkm41/DigitalMetamaterial/',modelingtype,'Config',sprintf('%d', config),'.txt'], '\t', 1, 0);
        else
            data_config = dlmread(['C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\',modelingtype,'Config',sprintf('%d', config),'.txt'], '\t', 1, 0);
        end

        Storage = data_config(end,2);
        Loss = data_config(end,3);
        freq = data_config(end,1);

        popc1(k).Loss=Loss;
        popc1(k).Storage=Storage/1e6; %MPa
        popc1(k).freq=freq;
        popc1(k).Delta=Loss/Storage;
        
        popc1(k).Cost=[abs(Loss/Storage-TargetDelta)/TargetDelta, abs(Storage/1e6-TargetStorage)/TargetStorage];  % tan delta, Storage (MPa)

        
        % Convert to character array (string of digits)
        ternaryStr = char('0' + popc2(k).Position);  % same as your binary logic
        ternaryStr = ternaryStr(:)';             % make row vector
        config = base2dec(ternaryStr, 3);        % convert ternary string to integer

        % Make inp
        Modeling_SVT(config, ternaryStr, UseServer, modelingtype)

        % run abaqus input file and call a python code to extract moduli
        if UseServer
            a=system(['/var/DassaultSystemes/SIMULIA/Commands/abaqus job=',modelingtype,'Config',sprintf('%d', config),' input=/home/rkm41/DigitalMetamaterial/', modelingtype, 'Config', sprintf('%d', config),'.inp interactive ask_delete=OFF']);
            a=system(['/var/DassaultSystemes/SIMULIA/Commands/abaqus python /home/rkm41/DigitalMetamaterial/ConfigRun.py ',sprintf('%d', config), ' ', modelingtype, ' ', num2str(UseServer)]);
        else
            a=system(['abaqus job=',modelingtype,'Config',sprintf('%d', config),' input=C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\', modelingtype, 'Config', sprintf('%d', config),'.inp interactive ask_delete=OFF']);
            a=system(['abaqus python C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\ConfigRun.py ',sprintf('%d', config), ' ', modelingtype, ' ', num2str(UseServer)]);
        end

        %E vs E' for the configs
        if UseServer
            data_config = dlmread(['/home/rkm41/DigitalMetamaterial/',modelingtype,'Config',sprintf('%d', config),'.txt'], '\t', 1, 0);
        else
            data_config = dlmread(['C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\',modelingtype,'Config',sprintf('%d', config),'.txt'], '\t', 1, 0);
        end

        Storage = data_config(end,2);
        Loss = data_config(end,3);
        freq = data_config(end,1);

        popc2(k).Loss=Loss;
        popc2(k).Storage=Storage/1e6; %MPa
        popc2(k).freq=freq;
        popc2(k).Delta=Loss/Storage;
        popc2(k).Cost=[abs(Loss/Storage-TargetDelta)/TargetDelta, abs(Storage/1e6-TargetStorage)/TargetStorage];  % tan delta, Storage (MPa)
    end
    popc = [popc1; popc2];
    
    % Mutation
    popm=repmat(empty_individual,nMutation,1);
    parfor k=1:nMutation
        
        i=randi([1 nPop]);
        p=pop(i);
        
        popm(k).Position=Mutate(p.Position,mu);
        

        % Convert to character array (string of digits)
        ternaryStr = char('0' + popm(k).Position);  % same as your binary logic
        ternaryStr = ternaryStr(:)';             % make row vector
        config = base2dec(ternaryStr, 3);        % convert ternary string to integer

        % Make inp
        Modeling_SVT(config, ternaryStr, UseServer, modelingtype)

        % run abaqus input file and call a python code to extract moduli
        if UseServer
            a=system(['/var/DassaultSystemes/SIMULIA/Commands/abaqus job=',modelingtype,'Config',sprintf('%d', config),' input=/home/rkm41/DigitalMetamaterial/', modelingtype, 'Config', sprintf('%d', config),'.inp interactive ask_delete=OFF']);
            a=system(['/var/DassaultSystemes/SIMULIA/Commands/abaqus python /home/rkm41/DigitalMetamaterial/ConfigRun.py ',sprintf('%d', config), ' ', modelingtype, ' ', num2str(UseServer)]);
        else
            a=system(['abaqus job=',modelingtype,'Config',sprintf('%d', config),' input=C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\', modelingtype, 'Config', sprintf('%d', config),'.inp interactive ask_delete=OFF']);
            a=system(['abaqus python C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\ConfigRun.py ',sprintf('%d', config), ' ', modelingtype, ' ', num2str(UseServer)]);
        end

        %E vs E' for the configs
        if UseServer
            data_config = dlmread(['/home/rkm41/DigitalMetamaterial/',modelingtype,'Config',sprintf('%d', config),'.txt'], '\t', 1, 0);
        else
            data_config = dlmread(['C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\',modelingtype,'Config',sprintf('%d', config),'.txt'], '\t', 1, 0);
        end

        Storage = data_config(end,2);
        Loss = data_config(end,3);
        freq = data_config(end,1);

        popm(k).Loss=Loss;
        popm(k).Storage=Storage/1e6; %MPa
        popm(k).freq=freq;
        popm(k).Delta=Loss/Storage;

        popm(k).Cost=[abs(Loss/Storage-TargetDelta)/TargetDelta, abs(Storage/1e6-TargetStorage)/TargetStorage];  % tan delta, Storage (MPa)
        
    end

    % Neighbor
    popn=repmat(empty_individual,nNeighbor,1);
    parfor k=1:nNeighbor
        
        i=randi([1 nPop]);
        p=pop(i);
        
        popn(k).Position=Neighbor(p.Position);
        

        % Convert to character array (string of digits)
        ternaryStr = char('0' + popn(k).Position);  % same as your binary logic
        ternaryStr = ternaryStr(:)';             % make row vector
        config = base2dec(ternaryStr, 3);        % convert ternary string to integer

        % Make inp
        Modeling_SVT(config, ternaryStr, UseServer, modelingtype)

        % run abaqus input file and call a python code to extract moduli
        if UseServer
            a=system(['/var/DassaultSystemes/SIMULIA/Commands/abaqus job=',modelingtype,'Config',sprintf('%d', config),' input=/home/rkm41/DigitalMetamaterial/', modelingtype, 'Config', sprintf('%d', config),'.inp interactive ask_delete=OFF']);
            a=system(['/var/DassaultSystemes/SIMULIA/Commands/abaqus python /home/rkm41/DigitalMetamaterial/ConfigRun.py ',sprintf('%d', config), ' ', modelingtype, ' ', num2str(UseServer)]);
        else
            a=system(['abaqus job=',modelingtype,'Config',sprintf('%d', config),' input=C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\', modelingtype, 'Config', sprintf('%d', config),'.inp interactive ask_delete=OFF']);
            a=system(['abaqus python C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\ConfigRun.py ',sprintf('%d', config), ' ', modelingtype, ' ', num2str(UseServer)]);
        end

        %E vs E' for the configs
        if UseServer
            data_config = dlmread(['/home/rkm41/DigitalMetamaterial/',modelingtype,'Config',sprintf('%d', config),'.txt'], '\t', 1, 0);
        else
            data_config = dlmread(['C:\Users\BrinsonLab\Desktop\DigitalMetamaterial\Codes\',modelingtype,'Config',sprintf('%d', config),'.txt'], '\t', 1, 0);
        end

        Storage = data_config(end,2);
        Loss = data_config(end,3);
        freq = data_config(end,1);

        popn(k).Loss=Loss;
        popn(k).Storage=Storage/1e6; %MPa
        popn(k).freq=freq;
        popn(k).Delta=Loss/Storage;

        popn(k).Cost=[abs(Loss/Storage-TargetDelta)/TargetDelta, abs(Storage/1e6-TargetStorage)/TargetStorage];  % tan delta, Storage (MPa)
               
    end
    
    % Merge
    pop=[pop
         popc
         popm
         popn];
     
    % Non-Dominated Sorting
    [pop F]=NonDominatedSorting(pop);

    % Calculate Crowding Distance
    pop=CalcCrowdingDistance(pop,F);

    % Sort Population
    [pop F]=SortPopulation(pop);
    
    % Truncate
    pop=pop(1:nPop);
    
    % Non-Dominated Sorting
    [pop, F]=NonDominatedSorting(pop);

    % Calculate Crowding Distance
    pop=CalcCrowdingDistance(pop,F);

    % Sort Population
    [pop, F]=SortPopulation(pop);
    
    % Store F1
    F1=pop(F{1});
    
    % Show Iteration Information
    disp(['Iteration ' num2str(it) ': Number of F1 Members = ' num2str(numel(F1))]);
    
    vars_to_save = {'pop', 'F', 'F1'};
    save(fullfile(output_folder, ['NSGA2_Population_',num2str(it),'.mat']), vars_to_save{:});
    
end

delete(gcp('nocreate'));