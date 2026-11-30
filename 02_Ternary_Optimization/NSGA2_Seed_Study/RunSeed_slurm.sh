#!/bin/bash
#SBATCH --job-name=DM_seed
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --output=DM_seed_%j.out
#SBATCH --error=DM_seed_%j.err

# Only needed if your cluster uses SLURM (like your Run1D3*.sh); use RunSeed.sh if it uses PBS (like your RunDM.sh).
# No memory/GPU request: Abaqus + MATLAB on one core.   Usage: sbatch --export=ALL,SEED=1,TARGET_E=250,TARGET_D=0.4 RunSeed_slurm.sh
cd $SLURM_SUBMIT_DIR
export BASE=$SLURM_SUBMIT_DIR
export NWORK=1
export ABAQUS_CMD=$(command -v abaqus || echo /var/DassaultSystemes/SIMULIA/Commands/abaqus)
MATLAB=$(command -v matlab || echo /usr/local/MATLAB/R2022a/bin/matlab)

$MATLAB -nodisplay -batch "NSGA2_Seed" > seed${SEED}_${TARGET_E}.log 2>&1
