MESH CONVERGENCE USING YOUR ORIGINAL WORKFLOW

This package is organized around the workflow in your uploaded files:
- Modeling.m: section/material assignment from the 36-bit string
- ConfigRun.py: reads the ODB and writes Frequency / Storage / Loss
- ConfigurationsST.m, ConfigurationsSV.m, ConfigurationsVT.m: pair labels and
  original binary mapping
- NewPlotResults.m: original RGB colors and plotting convention

Files:
1) MeshStudy_UsingYourWorkflow.m
   Generates three mesh templates, creates nine pair/mesh-specific INP files,
   runs Abaqus, calls ConfigRun_VolumeIntegration.py, saves MAT files and plots.
2) ModelingMesh.m
   Generalized adaptation of your Modeling.m. It uses the same ST/SV/VT
   bit-to-material mapping, but avoids the fixed 114596-line copy count.
3) ConfigRun_VolumeIntegration.py
   Adapted from your ConfigRun.py. It keeps the same TSV header and output
   columns (Frequency, Storage, Loss), so MATLAB can process the outputs in
   the same way as your original scripts. It replaces the unweighted sums with
   complex volume integration over C3D8R integration points.

MESH LEVELS:
- Coarse: 12 x 12 x 1 elements per 3 mm pixel (5,184 total)
- Current: 24 x 24 x 2 elements per pixel (41,472 total)
- Fine: 36 x 36 x 3 elements per pixel (139,968 total)

The source geometry/materials are read from SampleConfig03.inp. The driver
creates 3 mesh templates and then 9 material-assigned decks:
ST_Coarse_Checkerboard.inp, ST_Current_Checkerboard.inp,
ST_Fine_Checkerboard.inp, and equivalent SV and VT decks.

IMPORTANT HOMOGENIZATION DETAIL:
Your original ConfigRun.py sums Sxx and Exx over all integration points without
volume weights, and divides the imaginary stress sum by the real strain sum.
That is not a general volume-averaged complex modulus. The adapted version
computes:
  <Sxx*>_V = sum(Sxx*_ip dV_ip) / sum(dV_ip)
  <Exx*>_V = sum(Exx*_ip dV_ip) / sum(dV_ip)
  Eeff* = <Sxx*>_V / <Exx*>_V
  Storage = real(Eeff*)
  Loss = abs(imag(Eeff*))
This is actual numerical volume integration. For C3D8R, dV_ip is calculated
from the element Jacobian at the reduced integration point multiplied by the
Gauss weight 8. IVOL is not requested because it is not available for the
linear steady-state dynamics procedure.

RUN:
- Put this package's .m and .py files plus SampleConfig03.inp in one folder.
- Open MeshStudy_UsingYourWorkflow.m in MATLAB.
- Set ABAQUS_CMD and N_CPUS.
- Run the script. It creates the nine INP decks in that folder and calls Abaqus.

No Abaqus runs have been executed in this environment. Validate the first
generated INP with Abaqus before running all nine; check .dat/.msg/.sta if
there is a solver error. The current-resolution generated mesh has the same
element count and nominal 24x24x2-per-pixel resolution as your supplied deck,
but is regenerated as a regular structured mesh rather than reusing its
original node numbering.
