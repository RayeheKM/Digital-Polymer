@echo off
cd /d "%~dp0"
for %%V in (V0 V1 V1b) do (
 for %%C in (0 1 2 3 4 5) do (
  if not exist %%V_config%%C_homogenized.txt (
    call abaqus job=%%V_config%%C input=%%V_config%%C.inp int
    call abaqus python ConfigRun_Gradient.py %%V_config%%C.odb %%V_config%%C_homogenized.txt
  )
 )
)
echo ALL_DONE> all_done.flag
