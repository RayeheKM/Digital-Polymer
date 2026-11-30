% NSGA2_Seed.m  --  your NSGA2.m (SVT model, NSGA-II, nPop = 100, MaxIt = 10, same crossover / mutation / neighbor
% operators and rates), but with
%   * the random seed, the target and the folders given as environment variables (so several seeds can run at once),
%   * all random numbers drawn on the client (reproducible for a given seed), only the Abaqus runs are parallel (xargs -P NWORK),
%   * one working folder per job (no file collisions between workers or seeds),
%   * restart from the last saved population if the job is killed.
%
%   Environment variables (all optional):
%     SEED       random seed                          default 1
%     TARGET_E   target storage modulus [MPa]         default 250
%     TARGET_D   target tan delta                     default 0.4
%     BASE       folder with SampleConfig03.inp, ConfigRun_Seed.py, EvalDesign.m ...   default = current folder
%     NWORK      number of Abaqus jobs run at the same time (xargs, no Parallel Toolbox)   default 1
%     ABAQUS_CMD abaqus command                       default 'abaqus' if on the PATH, else your /var/DassaultSystemes path
%     DRYRUN=1   test without Abaqus (fake properties)
%     MAXIT, NPOP  override generations / population (only for testing)
clc; close all;

SEED = str2double(getenv('SEED'));          if isnan(SEED), SEED = 1; end
TargetStorage = str2double(getenv('TARGET_E')); if isnan(TargetStorage), TargetStorage = 250; end  % MPa
TargetDelta   = str2double(getenv('TARGET_D')); if isnan(TargetDelta),   TargetDelta   = 0.4; end
BASE = getenv('BASE');  if isempty(BASE), BASE = pwd; end
NWORK = str2double(getenv('NWORK'));  if isnan(NWORK), NWORK = 1; end

tag = sprintf('%dMPa%02dtandelta_seed%d', round(TargetStorage), round(TargetDelta*10), SEED);
output_folder = fullfile(BASE, 'Seeds', tag);
WORK = fullfile(output_folder, 'work');
if ~exist(WORK,'dir'), mkdir(WORK); end
addpath(BASE);
fprintf('Seed %d, target (%g MPa, %g), output in %s\n', SEED, TargetStorage, TargetDelta, output_folder);


%% NSGA-II parameters (identical to NSGA2.m)
nVar = 36;
MaxIt = 10;   if ~isnan(str2double(getenv('MAXIT'))), MaxIt = str2double(getenv('MAXIT')); end
nPop = 100;   if ~isnan(str2double(getenv('NPOP'))),  nPop  = str2double(getenv('NPOP'));  end
pCrossover = 0.7;   nCrossover = 2*round(pCrossover*nPop/2);
pMutation  = 0.4;   nMutation  = round(pMutation*nPop);   mu = 0.02;
pNeighbor  = 0.4;   nNeighbor  = round(pNeighbor*nPop);

empty_individual.Position=[]; empty_individual.Loss=[]; empty_individual.Storage=[]; empty_individual.Delta=[];
empty_individual.freq=[]; empty_individual.Cost=[]; empty_individual.Rank=[]; empty_individual.DominationSet=[];
empty_individual.DominatedCount=[]; empty_individual.CrowdingDistance=[];

%% restart: find the last saved generation
last = -1;
for k = 0:MaxIt
    if exist(fullfile(output_folder, ['NSGA2_Population_' num2str(k) '.mat']),'file'), last = k; end
end

if last >= 0
    S = load(fullfile(output_folder, ['NSGA2_Population_' num2str(last) '.mat']));
    pop = S.pop;  F = S.F;
    fprintf('Restarting from generation %d\n', last);
else
    %% Initial population (saved as NSGA2_Population_0.mat)
    rng(SEED, 'twister');
    P0 = cell(nPop,1);
    for i = 1:nPop, P0{i} = randi([0 2], 1, nVar); end
    pop = EvaluateAll(P0, 'init', empty_individual, TargetStorage, TargetDelta, BASE, WORK);
    [pop, F] = NonDominatedSorting(pop);
    pop = CalcCrowdingDistance(pop, F);
    [pop, F] = SortPopulation(pop);
    F1 = pop(F{1});
    save(fullfile(output_folder, 'NSGA2_Population_0.mat'), 'pop', 'F', 'F1', 'SEED', 'TargetStorage', 'TargetDelta');
    last = 0;
end

%% Main loop
for it = last+1:MaxIt
    rng(SEED*1000 + it, 'twister');                 % reproducible, also after a restart

    cand = {};                                      % candidate positions of this generation
    for k = 1:nCrossover/2
        p1 = pop(randi([1 nPop])).Position;  p2 = pop(randi([1 nPop])).Position;
        [c1, c2] = Crossover(p1, p2);
        cand{end+1,1} = c1; cand{end+1,1} = c2; %#ok<SAGROW>
    end
    for k = 1:nMutation
        cand{end+1,1} = Mutate(pop(randi([1 nPop])).Position, mu); %#ok<SAGROW>
    end
    for k = 1:nNeighbor
        cand{end+1,1} = Neighbor(pop(randi([1 nPop])).Position); %#ok<SAGROW>
    end

    popNew = EvaluateAll(cand, sprintf('g%d', it), empty_individual, TargetStorage, TargetDelta, BASE, WORK);

    pop = [pop; popNew];
    [pop, F] = NonDominatedSorting(pop);
    pop = CalcCrowdingDistance(pop, F);
    [pop, F] = SortPopulation(pop);
    pop = pop(1:nPop);                              % truncate
    [pop, F] = NonDominatedSorting(pop);
    pop = CalcCrowdingDistance(pop, F);
    [pop, F] = SortPopulation(pop);
    F1 = pop(F{1});

    disp(['Iteration ' num2str(it) ': Number of F1 Members = ' num2str(numel(F1)) ...
          ', best max error = ' num2str(100*min(arrayfun(@(p) max(p.Cost), pop)), '%.2f') ' %']);
    save(fullfile(output_folder, ['NSGA2_Population_' num2str(it) '.mat']), 'pop', 'F', 'F1', 'SEED', 'TargetStorage', 'TargetDelta');
end

disp('DONE');
