# User guide (version 3.0)

PV J-V Simulator generates healthy and soft-fault J-V curves of a photovoltaic cell (perovskite solar cell case study)
and computes standard J-V metrics. It accompanies the article cited in the README.

## 1. Requirements and start

- MATLAB R2020a or newer (the metric plot uses `boxchart`).
- Copy the repository to a folder, open it in MATLAB and run:

```matlab
JV_Simulator
```

The main window opens with the DDM (double-diode model) and "Nominal set 1" selected.

## 2. Main window

![Main window of PV J-V Simulator v3.0](images/main_window.png)

*Figure 1. Main window of the simulator (version 3.0) with the default settings: DDM, Nominal set 1, healthy tolerance 1 %, Lower 0.90-0.95, Higher 1.05-1.10.*

**Row 1 - selection**

- *PV Type*: nominal parameter set (Nominal set 1 reproduces Table 1 of the article).
- *Model*: SDM, DDM or TDM. The article uses DDM. TDM is experimental and was not used in the article.
- *Apply Selection*: loads the nominal values of the chosen set and model into the table. The text on the left shows the active selection.

**Row 2-4 - tolerance and fault ranges**

- *Default tol %*: relative tolerance of healthy parameters (0.01 = +/-1 %). Fills the "tol %" column.
- *ALL* next to it: ticks or clears the "Healthy (x)" column for all parameters.
- *Lower min* and *Lower max*: fault range below nominal, as fractions of the nominal value (0.90-0.95 = 90-95 %). Lower min offers 0.10 to 0.90 in steps of 0.05; Lower max offers 0.50, 0.55, 0.60, 0.65, 0.70, 0.75, 0.80, 0.85, 0.90, 0.92, 0.95, 0.97, 0.98, 0.99. *ALL* next to them ticks or clears "Lower (x)".
- *Higher min* and *Higher max*: fault range above nominal (1.05-1.10 = 105-110 %). Higher min offers 1.01, 1.02, 1.03, 1.05, 1.08, 1.10, 1.15, 1.20, 1.25, 1.30, 1.35, 1.40, 1.45, 1.50; Higher max offers 1.05 to 3.00 in steps of 0.05. *ALL* next to them ticks or clears "Higher (x)".
- The pairs are linked: items of a max list that are lower than or equal to the selected min, and items of a min list that are greater than or equal to the selected max, are shown in grey and cannot be selected (the previous value is restored).
- *Num Sims*: number of simulated curves per class.
- Min must not exceed max; otherwise a warning appears and the range is not updated.

**Parameter table** (editable cells can be changed by hand)

| Column | Meaning |
|---|---|
| Parameter, Nominal | the ten DDM parameters and their nominal values (Jph, Vref, n, Rs, Rsh, d_perovskite, d_ETL, d_HTL, mu_n, mu_p) |
| Healthy (x), tol %, Healthy Range | tick to scatter this parameter inside +/- tol around nominal. The tol % cell is editable: *Default tol %* fills all rows, and any row can then be overwritten (0-50 %); Healthy Range updates automatically |
| Lower (x), Lower Range | tick to create a "parameter low" fault class |
| Higher (x), Higher Range | tick to create a "parameter high" fault class |
| Num Sims | curves per class |

**Bottom buttons:** *Save Result*, *Run Simulation*, *Visualization* and *Extract LES29* (the last two are enabled after a run).

## 3. How the simulation works

- A "Healthy" class is always created: all ticked parameters are drawn uniformly from nominal x (1 +/- tol).
- For every ticked *Lower* or *Higher* box, one fault class is created. In that class, one parameter is drawn uniformly from its fault range, and all other parameters are drawn from their healthy tolerance (one fault at a time).
- Parameters whose *Healthy (x)* box is not ticked stay at their nominal value.
- Only ticked boxes are used. The *ALL* buttons only tick or clear the boxes of their column; the simulation reads the table at the moment *Run Simulation* is pressed. A class is created only for a ticked Lower (x) or Higher (x) box, and the Nominal column of the table is used as the nominal value.
- Voltage grid: 0-1.3 V, 300 points. Curves are clipped to zero current at and above open circuit.
- The random generator is seeded (`rng(42)`), so a run with the same settings is reproducible.
- Number of curves = (1 + number of Lower classes + number of Higher classes) x Num Sims.

## 4. Reproducing the dataset of the article

1. PV Type: Nominal set 1, Model: DDM, press *Apply Selection*.
2. Default tol % = 0.01, Lower 0.90 - 0.95, Higher 1.05 - 1.10 (these are the defaults).
3. Press the three *ALL* buttons so that Healthy, Lower and Higher are ticked for all ten parameters.
4. Set Num Sims = 1000.
5. Press *Run Simulation*. This gives 1 healthy class and 20 fault classes: 21,000 curves.

## 5. Visualization

Press *Visualization* after a run. The window opens on the same monitor as the main window.

- *Mode list* (top left): "IV Curves" or "Metric Distribution".
- *Metric table*: tick "Show" for the metrics to plot (Jsc, Voc, Pmax, J_Pmax, V_Pmax, FF, FFmax, int_JdV, int_VdJ, slope_fit, intercept_fit). At most 4 metrics can be ticked at once.
- *Run list* (bottom left): "All Runs" or a single fault class.
- IV Curves: all curves of the selected class (or all classes).
- Metric Distribution: every ticked metric gets its own sub-plot (1 metric: one plot, 2 metrics: two plots one above the other, 3-4 metrics: 2 x 2 layout). The metric name is above each sub-plot and the X axis shows the fault classes (parameter and direction), one box per class. The Y axis carries the unit.

![Visualization card, Metric Distribution mode](images/visualization_metric_distribution.png)

*Figure 3. Visualization card in Metric Distribution mode with two metrics ticked (Pmax and FF), all fault classes (All Runs).*

Comment: each ticked metric has its own sub-plot, with the metric name above it and one box per class (Healthy followed by the Lower and Higher fault classes) on the X axis. Each box summarizes the values of the metric over all simulated curves of the class (median, quartiles, whiskers and outliers). In this example, the Pmax of the Jph and Vref classes is clearly shifted from the healthy class, whereas most transport-layer thickness and mobility classes overlap with it, which agrees with the limited distinguishability of these classes reported in the article. The values depend on the simulation settings and on the random sample.

## 6. LES29 feature extraction

After a run, press *Extract LES29*. The function implements Section 2.3 of the article:

1. Each curve is normalized, u = V/Voc, where Voc is the first voltage at which the current density reaches zero.
2. The curve is split into four electrical regions (short-circuit vicinity, pre-knee, knee, high voltage) and into 10 segments distributed 1 / 4 / 3 / 2 over them, equally spaced inside each region.
3. A straight line J = aV + b is fitted by least squares in every segment.
4. The 29 descriptors are the deviations from the healthy reference of the 10 segment-centre currents, the 10 segment slopes and the 9 adjacent-slope differences.

The healthy reference is the mean of the first 60 % of the healthy curves.

After pressing *Extract LES29*, a dialog window titled "LES29 region boundaries" asks how the region boundaries are obtained.

![LES29 region boundaries dialog](images/les29_boundaries_dialog.png)

*Figure 2. Dialog shown after pressing Extract LES29.*

The boundaries split the normalized curve (u = V/Voc) into the four electrical regions, so the choice changes the segments and therefore the extracted features.

- *Healthy-derived* (default button): the boundaries are computed from the mean healthy reference curve, as in the method of the article. The short-circuit boundary is fixed at u = 0.12. The knee onset is the first point after u = 0.30 at which the magnitude of the current-density gradient reaches 15 % of its maximum, and the knee end is the first following point that reaches 65 %. The values depend on the simulation settings (model, tolerances, nominal parameters). For the default DDM settings they can differ from the values reported in the article by one grid step.
- *Article values*: the fixed boundaries reported in the article, 0.12, 0.9133, 0.9667 and 1.0, are used regardless of the simulation settings. Choose this option to obtain descriptors that are directly comparable with the article.
- *Cancel*: no extraction is performed.

After the choice, the program asks where to save the features, and then shows the segmentation figure.

The result can be saved as a `.mat` file (variable `LES`) or as a `.csv` file. With N curves in total (all classes, including the healthy class), `LES` contains:

| Field | Size | Meaning |
|---|---|---|
| `X` | N x 29 | LES29 descriptors: deviations from the healthy reference. Columns 1-10 are centre-current deviations (A/cm^2), columns 11-20 are local-slope deviations (A/cm^2/V), columns 21-29 are adjacent-slope-difference deviations (A/cm^2/V). |
| `featureNames` | 1 x 29 cell | Column names: `dJc_S1` ... `dJc_S10`, `dSlope_S1` ... `dSlope_S10`, `dDeltaSlope_S1_S2` ... `dDeltaSlope_S9_S10`. |
| `y` | N x 1 | Class index of each row; 1 is the healthy class. |
| `classNames` | F x 1 cell | Class names; `classNames{y(i)}` is the class of row i. |
| `sampleIdx` | N x 1 | Index of the curve inside its class. |
| `isReference` | N x 1 logical | True for the healthy curves used to compute the reference (first 60 % of the healthy class). |
| `isFault` | N x 1 logical | True for fault classes (all except Healthy); use it to build the fault-classification dataset. |
| `referenceMean` | 1 x 29 | Mean raw descriptors of the healthy reference, subtracted to obtain `X`. |
| `regionBoundaries` | 1 x 4 | Upper normalized-voltage boundary of each region: short-circuit vicinity, pre-knee, knee, high voltage. |
| `segmentEdges` | 1 x 11 | Normalized-voltage edges of the 10 segments. |
| `boundaryMode` | text | `healthy` (derived from the healthy curves) or `paper` (values from the article). |
| `nReference` | scalar | Number of healthy reference curves. |
| `uGrid`, `meanHealthyJ` | 300 x 1 | Normalized voltage and mean healthy current density, used only for the segmentation figure. |

In the `.csv` file the columns are the 29 features, followed by `Class` (class name) and `IsReference`. Curves for which a segment contains fewer than two points or no open-circuit voltage exists give NaN values.

Feature standardization, data partitioning and the classifiers (hybrid MLP-MST, KNN, LR, RBF-SVM) are not part of this MATLAB file.

## 7. Saving results

*Save Result* appends the current run to `PV_Simulator_Data.mat` in the current MATLAB folder (existing runs in the file are kept). Load it with:

```matlab
S = load('PV_Simulator_Data.mat');   % S.data_all is a cell array, one cell per saved run
run1 = S.data_all{1};
```

| Variable | Type / size | Meaning |
|---|---|---|
| `data_all{k}` | struct | The k-th saved run (k-th press of *Save Result*). |
| `.input.PV_type` | text | Selected nominal parameter set (for example "Nominal set 1"). |
| `.input.model` | text | Diode model used: SDM, DDM or TDM. |
| `.input.simulatorVersion` | text | Version of the simulator that produced the run. |
| `.input.randomSeed` | scalar | Seed of the random generator (42). |
| `.input.timestamp` | text | Date and time of the simulation. |
| `.input.numPerClass` | scalar | Number of curves in each class. |
| `.input.parameterTable` | 10 x 10 cell | The parameter table as used in the run: nominal values, Healthy (x) flags, tolerance in %, healthy ranges, Lower/Higher flags and ranges, Num Sims. |
| `.input.parameterTableColumns` | 1 x 10 cell | Column names of `parameterTable`. |
| `.input.nominal` | struct | Nominal value of each parameter, one field per parameter: `Jph_A_cm_2_` (A/cm^2), `Vref_V_` (V), `n`, `Rs`, `Rsh`, `d_perovskite`, `d_ETL`, `d_HTL` (thicknesses in m), `mu_n`, `mu_p`. |
| `.output.failureNames` | cell array of text, 1 x F | Name of every class, for example "Healthy", "Rs  low", "Rs  high". |
| `.output.failure(f)` | struct array, F elements | Class f, in the same order as `failureNames`. |
| `.output.failure(f).IV{i}` | 300 x 2 matrix | Curve i of class f: column 1 is voltage in V (0 to 1.3 V), column 2 is current density in A/cm^2. |

Class order: Healthy first, then all Lower classes (in table order), then all Higher classes. F = 1 + number of ticked Lower boxes + number of ticked Higher boxes, and every class contains Num Sims curves.

Example: plot all curves of class 3.

```matlab
r = S.data_all{1}.output;
disp(r.failureNames{3})
for i = 1:numel(r.failure(3).IV)
    plot(r.failure(3).IV{i}(:,1), r.failure(3).IV{i}(:,2)); hold on
end
```

What is not saved: the metrics shown in the visualization window. They can be recomputed from the saved curves.

## 8. Notes and limitations

- SDM and DDM both apply the thickness and mobility dependencies (Eqs. 8-9 of the article).
- The table labels Jph and Vref are model inputs, not Jsc and Voc of the simulated curve.
- Noise, process-specific tolerances and coupled faults are not part of the simulator.
- The simulator is a research tool for studying fault distinguishability; it is not a production screening tool.

## 9. Authorship and history

The original version of the software was created by Yuquan Feng as a student project ("Fault Classification in Perovskite
Solar Cells Using AI Methods in MATLAB") under the supervision of Damian Grzechca. Subsequent corrections were introduced
by Fatima Ez-Zahiri. The final version, including the functional changes, was prepared by Damian Grzechca.

## 10. Citation

If you use or modify the code, keep the NOTICE file and cite the article and the original code (see README and CITATION.cff).
