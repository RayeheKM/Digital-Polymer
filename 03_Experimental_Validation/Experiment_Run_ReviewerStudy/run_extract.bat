@echo off
cd /d "%~dp0"
for %%V in (V0 V1 V1b) do (
 for %%C in (0 1 2 3 4 5) do (
  if exist %%V_config%%C.odb call abaqus python ConfigRun_Experiment.py %%V_config%%C.odb %%V_config%%C_y.txt
 )
)
echo DONE> extract_done.flag
