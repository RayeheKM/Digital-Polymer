# Digital polymers: Thermally Programmable Viscoelastic Metamaterials

Code for the paper *"Digital polymers: Thermally Programmable Viscoelastic Metamaterials"* by Rayehe Karimi Mahabadi, Yang Weng, Richard Sheridan, Xiaoyue Ni and L. Catherine Brinson, *npj Computational Materials*.

**Data:** the simulation and experimental data (all sampled designs, optimization populations and experimental results) are in the Duke Research Data Repository: https://doi.org/10.7924/r4r602 (see also `Link_to_data.txt`). Folders 00–04 here have the same names as the folders of the dataset.

## Model

Each design is a 6 × 6 grid of 3 mm pixels in an 18 mm × 18 mm × 0.3 mm film of the PETMP-TATATO (PT) polymer. Each pixel is in one of three states: Soft (80 °C), Visco (55 °C) or Stiff (30 °C). The effective storage modulus E′ and loss tangent tan δ of a design are computed by finite element homogenization in Abaqus/Standard (direct steady-state dynamics at 1 Hz, C3D8R elements).

## Folders

| Folder | In the paper | Contents |
|---|---|---|
| `00_Common_and_Material/` | Fig. 2; Methods | `SampleConfig03.inp`: base Abaqus model of the 6 × 6 design. `ConfigRun.py`: homogenization of E′ and tan δ from the Abaqus output. DMA data and master curves of PT, and the scripts that build and plot the master curves. |
| `01_Design_Space_Triangle/` | Figs. 4–5; Supplementary Notes 1–2 | `Modeling.m` and `ConfigurationsST/SV/VT.m`: sampling of the binary designs (3,376 per state pair) and the Abaqus runs. `GetConfigData.m`, `NewPlotResults.m`, `PlotConfigurations.m`: plotting. `triangle_summary.csv`: E′ and E″ of all 10,128 binary designs. `envelope_csv/`: property envelopes (Supplementary Note 1). `plot_5050.py`: figures of the designs with equal volume fractions of two states (Supplementary Note 2). |
| `02_Ternary_Optimization/` | Figs. 8–9, Table 1; Supplementary Notes 3–4 | `NSGA2.m` with its operators (`Crossover.m`, `Mutate.m`, `Neighbor.m`, `NonDominatedSorting.m`, `CalcCrowdingDistance.m`, `SortPopulation.m`, `Dominates.m`) and `Modeling_SVT.m` for three-state designs. `PlotNSGA2.m`, `PlotTrinaryDesign.m`: plotting. `RunDM.sh`: cluster job script. `NSGA2_Seed_Study/`: repeated runs with different random seeds (Supplementary Note 4). |
| `03_Experimental_Validation/` | Figs. 10–11, Table 2; Supplementary Note 7 | `Updated_Experiment_ViscoelsaticModel.m`, `ExperimentViscoelasticConfigs.m`: finite element model of the heated PT film built from the measured infrared temperature maps. `ExperimentConfigHomogenization.py`: homogenization. `Simulation_Experiment_Histograms.m`: comparison plots. `Experiment_Run_ReviewerStudy/`: run scripts and homogenized results of the film simulations. |
| `04_Review_Studies/` | Supplementary Notes 6 and 8 | `Heater_Pitch_Gradient_Study/`: effect of lateral heat spreading (Supplementary Note 6). `Mesh_Sensitivity/`: mesh convergence (Supplementary Note 8). `Temperature_Gradient_Viscoelastic/`, `Temperature_Gradient_ViscoStiff_Small/`, `Circular_Heater_Study/`: additional studies of non-uniform pixel temperatures. |
| `05_3D_Printed/` | Figs. 12–14 | `masterCurves_3DPrint.m`: writes the viscoelastic properties of VeroCyan and Agilus30 for Abaqus from their master curves (master-curve and shift-factor files included). `PlotMasterCurve_3DPrint.m`, `TabularViscoelasticMaterial.m`: helper scripts. `Abaqus_inputs/`: template and input files of the printed designs. `ExtractResults_3DPrintSamples.py`: extracts E′ and E″ from the Abaqus results. `Designs/`: pixel map (`.png`) and simulated E′ and E″ at 1 Hz (`.txt`, MPa) of each printed design. |

## Requirements

- Abaqus/Standard 2019 or later
- MATLAB
- Python 3 (scripts that read Abaqus results run with `abaqus python`)

## Running

1. The scripts contain the authors' local and cluster paths (for example `C:\Users\BrinsonLab\...` and `/home/rkm41/...`). Change these to your own folders before running.
2. Generate the designs and their Abaqus input files from `SampleConfig03.inp` with `Modeling.m` (binary designs) or `NSGA2.m` (three-state designs).
3. Run each input file with `abaqus job=<name> interactive`.
4. Compute E′ and tan δ with `abaqus python ConfigRun.py`, then plot with the scripts in each folder.

Abaqus output files (`.odb`, `.dat`, `.msg`) are not included; they can be regenerated with the scripts.

## License

MIT License (see `LICENSE`).
