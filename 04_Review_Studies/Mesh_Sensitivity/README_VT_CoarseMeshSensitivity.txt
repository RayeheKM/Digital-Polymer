VT-ONLY COARSE MESH SENSITIVITY STUDY

Main MATLAB driver:
  VT_CoarseMeshSensitivity_AttachedPattern.m

Required companion files in the same folder:
  SampleConfig03.inp
  ModelingMesh.m
  ConfigRun_VolumeIntegration.py

The driver runs only the VT pair and uses the exact 6x6 binary pattern
transcribed from the user's attached image. The VT mapping in ModelingMesh.m is:
  0 = Visco (V)
  1 = Stiff (T)

Pattern, top row first (0=V, 1=T):
  0 0 0 0 0 0
  1 0 0 0 1 0
  0 0 1 0 0 1
  0 0 0 1 1 0
  1 1 1 1 1 1
  0 0 0 0 0 0

Phase colors are sampled from the phase swatches in Fig. 8 of the supplied
manuscript:
  Soft  = RGB (204,102,102)
  Visco = RGB (217,190,102)
  Stiff = RGB (102,139,204)

VT uses only the Visco gold and Stiff blue colors in its pattern inset.
The pair-specific plot colors from NewPlotResults.m are not used to color
individual phases; they are not phase colors.

Mesh levels:
  2x2x1 elements per pixel = 144 total
  3x3x1 elements per pixel = 324 total
  4x4x1 elements per pixel = 576 total
  6x6x1 elements per pixel = 1,296 total
  8x8x1 elements per pixel = 2,304 total
  12x12x1 elements per pixel = 5,184 total

The x/y mesh is uniform and aligned with the 6x6 pixel boundaries. One C3D8R
element is used through the 0.3 mm thickness for all six meshes. The model
retains the geometry and boundary-condition setup generated from the supplied
SampleConfig03.inp material definitions and the existing workflow.

The Abaqus postprocessor computes the complex effective modulus using volume
integration of complex Sxx and Exx, followed by their ratio. It writes Storage
and Loss in the same TSV format as the original ConfigRun workflow.

Outputs:
  VT_AttachedPattern_MeshSensitivity.csv
  VT_AttachedPattern_MeshSensitivity_withErrors.csv
  VT_AttachedPattern_MeshSensitivity.png / .pdf / .fig
  VT_AttachedPattern_RelativeErrors.png / .pdf / .fig
  Individual mesh templates, VT input decks, ODBs, and result MAT/TXT files.

Important:
- Set ABAQUS_CMD and N_CPUS in the MATLAB driver for your computer.
- RUN_ABAQUS=true runs Abaqus. Set false only if you have already generated
  the matching TXT output files.
- The 12x12-per-pixel mesh is the finest mesh in this coarse-mesh series,
  not a proven converged reference. Do not claim convergence until the trend
  has been checked and, if necessary, compared against a finer mesh.
- This package has not been run in your local Abaqus installation.
