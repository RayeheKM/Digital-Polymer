CIRCULAR VT MODEL — 6x6 EXAMPLE

Files:
- CircularVT_Run.m
  Self-contained MATLAB driver. Reads the original material definitions from
  SampleConfig03.inp, generates the circular-inclusion mesh/deck, runs Abaqus,
  calls the homogenization script, and writes CSV/MAT results.
- CircularVT_24x24x2.inp
  Pre-generated Abaqus input deck for the same model.
- ConfigRun_VolumeIntegration.py
  Abaqus Python postprocessor. Uses complex volume integration of Sxx and Exx
  followed by their complex ratio, retaining Storage and Loss output columns.
- SampleConfig03.inp
  The original material source deck is required by MATLAB to extract the exact
  Soft/Visco/Stiff material definitions. Place this file in the same folder.

Model details:
- Geometry: 18 x 18 x 0.3 mm; 6 x 6 pixels, each 3 x 3 mm.
- VT pattern: same pattern as the previous mesh-sensitivity example.
- 0 = Visco-designated pixel; 1 = Stiff-designated pixel.
- Each Visco-designated pixel is replaced by a centered circle of diameter
  3 mm (radius 1.5 mm); all other material is Stiff.
- Mesh: 24 x 24 x 2 C3D8R elements per pixel; 41,472 total elements.
- Original loading and constraints: left face Ux=0; right face Ux=0.2 mm;
  one reference node constrained in Uy and Uz; 1 Hz steady-state dynamics.

RUN:
1. Put all four files in one directory.
2. Open CircularVT_Run.m in MATLAB.
3. Set ABAQUS_CMD and N_CPUS if needed.
4. Set REGENERATE_INP=true and RUN_ABAQUS=true.
5. Run the script.

Important interpretation:
- The circular boundary is represented by classifying the structured mesh
  elements by their in-plane centroids. It is therefore a mesh-resolved,
  staircase approximation of a circle, not a CAD-exact curved interface.
- At 24 elements per pixel, the in-plane element size is 0.125 mm.
- A circle of diameter equal to the 3 mm square side has pi/4 = 78.54% of
  the square area. Thus this comparison changes both geometry and Visco
  phase fraction. It is not a pure shape-only comparison.
- This is a mechanical geometry sensitivity case. It does not itself model
  thermal gradients or heat transfer between pixels.
- No Abaqus solver run has been performed here. Verify the first run locally
  and inspect the .msg/.dat/.sta files if Abaqus reports an error.
