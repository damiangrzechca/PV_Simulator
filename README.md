# Region-Aware LES Soft-Fault Simulator (DDM)

MATLAB simulator used to generate healthy and soft-fault J-V characteristics of a photovoltaic cell
(perovskite solar cell case study) with a double-diode model (DDM), and to extract region-aware
local electrical signatures (LES29) for directional soft-fault identification.

> Scope: this is a research code for studying soft-fault distinguishability from **simulated** J-V curves.
> It is not a production-ready screening tool, and it does not model device fabrication.

## How to cite

If you use this software or any part of it, please cite **both** the article and the original code:

- Article: Ez-Zahiri, F.; Grzechca, D.; Feng, Y.; Chruszczyk, L. *Region-Aware Local Electrical
  Signatures for Multiclass Soft-Fault Identification in Solar Cells.* Sensors 2026, 26, [ARTICLE DOI].
- Software (version 3.0): Ez-Zahiri, F.; Grzechca, D.; Feng, Y.; Chruszczyk, Ł. *Region-Aware LES
  Soft-Fault Simulator (DDM)*. Zenodo, https://doi.org/10.5281/zenodo.25805782
  (all versions: https://doi.org/10.5281/zenodo.25747690).
  Repository: https://github.com/damiangrzechca/PV_Simulator

GitHub shows a "Cite this repository" button based on `CITATION.cff`.

## License and reuse

Released under the Apache License 2.0 (see `LICENSE`).

You may use and modify this code freely, including for commercial work. If you redistribute the code or a
modified version, you must:

1. keep the `LICENSE` and `NOTICE` files, including the reference to the article and to the original code;
2. state clearly which files you changed;
3. keep the copyright and attribution notices in the source files.

Academic use: please cite the article and the original code (see above).

## What the simulator does

- Single-, double- and triple-diode models (SDM, DDM, TDM); the study uses the DDM.
- Ten model parameters: Jph, Vref, n, Rs, Rsh, d_perovskite, d_ETL, d_HTL, mu_n, mu_p.
- Healthy cells: parameters sampled within +/-1% of nominal values.
- Soft faults: one parameter at a time, 90-95% (lower) or 105-110% (higher) of nominal.
- J-V curves solved over 0-1.3 V with 300 points; 20 directional fault classes.
- LES29 extraction: region-aware segmentation (10 segments), center-current deviations,
  local-slope deviations and adjacent-slope differences relative to the healthy reference.

## Requirements

- MATLAB [VERSION] (toolboxes: [LIST OR "none"])

## Quick start

```matlab
% Clone the repository, open the folder in MATLAB and run:
JV_Simulator
```

![Main window of PV J-V Simulator v3.0](images/main_window.png)

Set the model, tolerances and fault ranges, press *Run Simulation*, then use *Visualization* to inspect the curves and metrics or *Extract LES29* to compute the 29 region-aware descriptors. See the [user guide](USER_GUIDE.md) for details.

## Repository structure

```
JV_Simulator.m   MATLAB GUI simulator (J-V curves, metrics, LES29 extraction)
USER_GUIDE.md    step-by-step user guide
images/          screenshots used in the documentation
LICENSE, NOTICE  Apache-2.0 license and attribution notice
CITATION.cff     citation metadata
```

## Modifying the code

You are welcome to modify and extend the simulator. When you publish a modified version:

- keep a link to the article and to the original code (DOI above) in your README;
- mark changed files, for example with a header line `% Modified by <name>, <date>: <what changed>`;
- keep the Apache-2.0 `LICENSE` and the `NOTICE` file.

## Limitations

Results depend on the adopted DDM, the prescribed parameter ranges and the simulated conditions.
Thickness and mobility dependencies (Eqs. 8-9 in the article) are empirical approximations of the
simulator, not universal physical laws. Measurement noise, process-specific tolerances, coupled faults and
other operating conditions are not part of the released simulator unless stated otherwise.

## Authorship and history

The original version of the software was created by Yuquan Feng as a student project ("Fault Classification in Perovskite
Solar Cells Using AI Methods in MATLAB") under the supervision of Damian Grzechca. Subsequent corrections were introduced
by Fatima Ez-Zahiri. The final version, including the functional changes, was prepared by Damian Grzechca.

## Contact

[Name, e-mail], Silesian University of Technology, Gliwice, Poland.
