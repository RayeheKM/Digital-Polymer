NSGA-II seed study (Reviewer 1, comment 5: "multiple-seed convergence metrics")
=============================================================================

What it does
  Repeats your NSGA-II optimisation (SVT model, nPop 100, 10 generations, same crossover/mutation/neighbor
  operators and rates, same cost = relative error in tan delta and E') for the target (250 MPa, 0.4)
  with 3 new random seeds. 100 + 10 x 150 = 1600 Abaqus runs per seed.
  Your existing run is the 4th run (seed 0) in the analysis.

Files (STANDALONE: everything needed is in this folder, including SampleConfig03.inp)
  NSGA2_Seed.m, EvaluateAll.m, EvalDesign.m          main code
  Crossover.m Mutate.m Neighbor.m Dominates.m
  NonDominatedSorting.m CalcCrowdingDistance.m SortPopulation.m    your operators, unchanged
  ConfigRun_Seed.py                                   your ConfigRun.py with file names as arguments (S11/E11, same sums)
  SampleConfig03.inp                                  your base input file (copy of Codes/SampleConfig03.inp)
  run_one.sh                                          runs one design (Abaqus + extraction), called by EvaluateAll.m
  WriteInp.m                                          writes the .inp of one design
  RunSeed.sh, submit_seeds.sh                         PBS, same as your RunDM.sh (nodes=1:ppn=1, no memory/time request)
  RunSeed_slurm.sh                                    only if your cluster is SLURM (like your Run1D3*.sh), CPU only
  analyze_seeds.py                                    run on your PC afterwards (reproduces Table E.3 for your existing runs)

Resources: same as your old RunDM.sh = 1 core, no RAM/walltime request (Abaqus jobs are small, the .inp is 7 MB).
  Each seed runs its 1600 Abaqus jobs one after another. The 3 seeds run as 3 separate jobs at the same time.
  Everything is relative to the folder you submit from; nothing is hard-coded to /home/rkm41.

Run
  1) make a folder on the HPC, upload NSGA2_Seeds.zip, unzip it there
  2) cd into that folder ; chmod +x submit_seeds.sh ; ./submit_seeds.sh
     (SLURM instead of PBS: sbatch --export=ALL,SEED=1,TARGET_E=250,TARGET_D=0.4 RunSeed_slurm.sh   for SEED=1,2,3)
  3) results: <folder>/Seeds/250MPa04tandelta_seed1/NSGA2_Population_0..10.mat
     (0 = random initial population, 1..10 = population after each generation; job folders in work/ are deleted
      after each evaluation; set KEEPFILES=1 to keep them)
  4) if a job is killed, submit it again: it restarts from the last saved generation
  Parallel: NWORK=<n> runs n Abaqus jobs at the same time per seed (xargs, needs no MATLAB Parallel Toolbox).
  Your licence: SRU 180 tokens, ~20 per job -> max ~9 jobs at once in total. 3 seeds x NWORK=2 = 6 jobs.

Direct run on the abaqus node (the SLURM node is drained):
  for s in 1 2 3; do SEED=$s TARGET_E=250 TARGET_D=0.4 BASE=$PWD NWORK=2 nohup /usr/local/MATLAB/R2022a/bin/matlab -nodisplay -batch "NSGA2_Seed" > seed${s}_250.log 2>&1 & done

Quick test of the setup without Abaqus (seconds; needs MATLAB, run inside the folder):
       DRYRUN=1 MAXIT=2 NPOP=20 SEED=99 matlab -nodisplay -r "NSGA2_Seed; exit"
  then delete Seeds/250MPa04tandelta_seed99.

Analysis (on your PC, Python with numpy/scipy), after copying the Seeds folder back:
  python analyze_seeds.py seeds_summary.csv orig=OptimizationData/250MPa04tandelta s1=Seeds/250MPa04tandelta_seed1 s2=... s3=...
