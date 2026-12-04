# F0AM model setup for Delaria et al. (2026)

**Manuscript:** Delaria et al. (2026), *Deep Convection of Formaldehyde Precursors Accelerates Photochemistry in the Upper Troposphere and Lower Stratosphere*.

This repository documents the F0AM model configurations used for the simulations described in the manuscript. It records the model setup and associated input fit files; it is not intended to reproduce general F0AM instructions covered in the F0AM manual (https://github.com/AirChem/F0AM).

## MATLAB setup scripts

| Script | Configuration |
|---|---|
| `DCOTSS_F0AM_SS.m` | DCOTSS steady-state simulation |
| `DCOTSS_Lagrangian_20220529case.m` | DCOTSS Lagrangian case simulation (29 May 2022) |
| `DC3_F0AM_SS.m` | DC3 steady-state simulation |
| `ACCLIP_F0AM_SS_WB57.m` | ACCLIP WB-57 steady-state simulation |
| `ACCLIP_TOGA_F0AM_SS.m` | ACCLIP TOGA steady-state simulation |
| `ACCLIP_F0AM_EastChinaLagrangian.m` | ACCLIP East China Lagrangian simulation |

The scripts document the configuration for each simulation, including active `InitConc` species and their initial concentration expressions and flags, selected `ChemFiles`, meteorological and photolysis inputs, dilution/background settings, run parameters, and other script-specific options. Scripts document the configuration specifically for F0AM runs with the additionally calculated VOCs. Modifications to these scripts used for additional runs to asses quality control, uncertainty, and model sensitivity are outlined in the main text and supplemental text of the manuscript. 


## Additional VOC fit files

The repository includes the fit files used to calculate the additional VOC concentrations (methanol, ethanol and/or isoprene, acetaldehyde, and acetone) used in the model setup. `VOCDC3fits.mat` is used for DCOTSS. ACCLIP uses the corresponding fit files, including `CH2OH_fit` and other species-specific fit files. These files are provided alongside the MATLAB setup scripts because they are inputs to the additional-VOC calculations.

## Dependencies and use

The scripts reference campaign input data, F0AM, chemistry/mechanism files, and project-specific MATLAB functions. These are not all included in this repository. Input paths and MATLAB search paths may need to be configured for the local environment. The repository documents the model setup and is not a self-contained runnable archive. The F0AM model core is found at: https://github.com/AirChem/F0AM.

## Notes

- The scripts are intended to document the configurations used for the manuscript; consult the F0AM manual for general model documentation.

