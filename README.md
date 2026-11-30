# Digital Polymers: Thermally Programmable Viscoelastic Metamaterials

Code and data for the manuscript *"Digital polymers: Thermally Programmable Viscoelastic Metamaterials"* (npj Computational Materials, under revision).
Model: 6x6 pixel Abaqus/Standard unit cell (`SampleConfig03.inp`, C3D8R), direct steady-state dynamics at 1 Hz, per-pixel material state Soft / Visco / Stiff, homogenized E' and tan(delta).

## Folders

| Folder | Manuscript | Contents |
|---|---|---|
| `00_Common_and_Material/` | Sec. 2, Fig. 2 | `SampleConfig03.inp` (base model), `ConfigRun.py` (Abaqus ODB homogenization: S11/E11 sums), DMA master-curve data (`MasterCurve.xlsx`, `PETMP-TATATO OLD wide bar*.xls`), master-curve scripts |
| `01_Design_Space_Triangle/` | Figs. 4-6, Appendix D | `Modeling.m` + `ConfigurationsST/SV/VT.m` (Hamming-stratified sampling of binary designs, `rng(1)`), plotting (`NewPlotResults.m`, `GetConfigData.m`), `data/` = **10,131 result files** (3,377 per pair: `STConfig*.mat` Soft-Stiff, `SVConfig*.mat` Soft-Visco, `VTConfig*.mat` Visco-Stiff; fields `Storage`, `Loss` in Pa, `freq`, `config`, `configMatrix`), `envelope_csv/` (envelope-convergence data, Appendix D) |
| `02_Ternary_Optimization/` | Figs. 8-9, Table 1, Appendix E | NSGA-II (`NSGA2.m` + operators, `Modeling_SVT.m`), `OptimizationData/<target>/NSGA2_Population_1..10.mat` for the five targets, plotting (`PlotNSGA2.m`, `PlotTrinaryDesign.m`), `NSGA2_Seed_Study/` = independent-seed repeats |
| `03_Experimental_Validation/` | Figs. 10-11, 13, Appendix F | experiment model from IR temperature maps (`Updated_Experiment_ViscoelsaticModel.m`, `ExperimentViscoelasticConfigs.m`), `Experiment_Run_ReviewerStudy/` = Python port (`gen_inp.py`), run scripts and homogenized results |
| `04_Review_Studies/` | Appendices A-C, F | mesh sensitivity, temperature-gradient studies (viscoelastic and visco/stiff), circular-heater study, heater-pitch / gradient-length study (scripts, summary csv, figures) |

## Running

1. Abaqus 2019+ with MATLAB (R2022a) and Python.
2. Edit the paths at the top of each script (`UseServer`, `directory`, base folders). Scripts currently contain the authors' Windows/HPC paths.
3. Generate designs with `Modeling.m` / `Configurations*.m`, run `abaqus job=... interactive`, homogenize with `abaqus python ConfigRun.py`, plot with `NewPlotResults.m`.

## Notes

- Large Abaqus output (`.odb`, `.inp`, `.dat`, ...) is not included; regenerate from the scripts.
- Optimization targets are named `<E' in MPa>MPa<tan delta x 10>tandelta`, e.g. `250MPa04tandelta` = (250 MPa, 0.4).
- The 3D-printed-sample data and master curves are in the repository root (`3D printed/`, `masterCurves_3DPrint.m`, ...).
