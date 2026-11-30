VT-ONLY MESH SENSITIVITY STUDY — MESH LEVELS

Main MATLAB driver:
  VT_CoarseMeshSensitivity_AttachedPattern.m

Required companion files in the same folder:
  SampleConfig03.inp
  ModelingMesh.m
  ConfigRun_VolumeIntegration.py

The driver runs only the VT pair and uses the 6x6 binary pattern transcribed
from the user's attached image. VT mapping:
  0 = Visco (V)
  1 = Stiff (T)

Pattern, top row first (0=V, 1=T):
  0 0 0 0 0 0
  1 0 0 0 1 0
  0 0 1 0 0 1
  0 0 0 1 1 0
  1 1 1 1 1 1
  0 0 0 0 0 0

Phase colors sampled from the phase swatches in Fig. 8 of the supplied manuscript:
  Soft  = RGB (204,102,102)
  Visco = RGB (217,190,102)
  Stiff = RGB (102,139,204)
VT uses Visco gold and Stiff blue in its pattern inset.

MESH LEVELS (elements per pixel in x and y; 2 elements through thickness):
  6x6x2   = 2,592 total C3D8R elements
  12x12x2 = 10,368 total C3D8R elements
  24x24x2 = 41,472 total C3D8R elements (original resolution)
  36x36x2 = 93,312 total C3D8R elements

Keeping two elements through the 0.3 mm thickness for every mesh isolates
the in-plane mesh refinement. The 6x6 pixel boundaries remain aligned with
the structured mesh. The model uses the geometry and material definitions
read from SampleConfig03.inp and the existing workflow.

The Abaqus postprocessor computes the complex effective modulus by volume
integration of complex Sxx and Exx separately, then takes their ratio.

Outputs include:
  VT_AttachedPattern_MeshSensitivity.csv
  VT_AttachedPattern_MeshSensitivity_withErrors.csv
  VT_AttachedPattern_MeshSensitivity.png / .pdf / .fig
  VT_AttachedPattern_RelativeErrors.png / .pdf / .fig
  Individual mesh templates, VT input decks, ODBs, and result MAT/TXT files.

Before running:
- Set ABAQUS_CMD and N_CPUS in the MATLAB driver as needed.
- Keep the four required files in the same folder.
- RUN_ABAQUS=true runs Abaqus locally.

The 36x36 mesh is finer than the original 24x24 mesh and provides a useful
reference for assessing whether the original 24x24 in-plane mesh is stable. No convergence
claim should be made until the computed results are reviewed. This package has
not been executed in the user's local Abaqus installation.
