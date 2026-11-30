#!/bin/bash
# Run from inside this folder. Submits 3 independent NSGA-II runs (seeds 1-3) for the target (250 MPa, tan delta = 0.4).
# PBS (default, like RunDM.sh). For SLURM replace the qsub line by:
#   sbatch --export=ALL,SEED=$s,TARGET_E=250,TARGET_D=0.4 RunSeed_slurm.sh
for s in 1 2 3; do
  qsub -v SEED=$s,TARGET_E=250,TARGET_D=0.4 RunSeed.sh
done
