#PBS -N DM_seed
#PBS -l nodes=1:ppn=1

# Same style as your RunDM.sh (PBS, 1 core, no memory request).
# SEED, TARGET_E, TARGET_D come from submit_seeds.sh (qsub -v).
cd $PBS_O_WORKDIR
export BASE=$PBS_O_WORKDIR
export NWORK=1
export ABAQUS_CMD=$(command -v abaqus || echo /var/DassaultSystemes/SIMULIA/Commands/abaqus)
MATLAB=$(command -v matlab || echo /usr/local/MATLAB/R2022a/bin/matlab)

$MATLAB -nodisplay -batch "NSGA2_Seed" > seed${SEED}_${TARGET_E}.log 2>&1
