# DiAna 2.2.0

First release on CRAN.

## Deprecated
* `retrieve_pregnancy_pids()` is deprecated and will be removed in the next release: use the PVgravID package (`remotes::install_github("Uppsala-Monitoring-Centre/PVgravID")`), as shown in the article "Pregnancy analyses with PVgravID".
* `hierarchycal_rates()` is renamed `hierarchical_rates()`; the old name still works, with a warning.
* `network_analysis()` has the new argument `drug_role`, as the other functions. `restriction = "suspects"` still works, with a warning: use `drug_role = c("PS", "SS")`.
* The arguments for the tables have clearer names: `drug_data`, `reac_data`, `demo_data`, and so on, instead of `temp_drug`, `temp_reac`, `temp_demo`. In `get_drugnames()`, `drug_data` and `drug_name_data` instead of `temp_d` and `temp_d_name`. The old names still work, with a warning.
* `new_descriptive()` is merged into `descriptive()`; the old name still works, with a warning. Pass the tables with the `*_data` arguments instead of `database`.

## Changes that may affect your scripts
* The ROR, PRR and IC are calculated with the pvda package, in `disproportionality_analysis()`, `disproportionality_trend()` and `disproportionality_comparison()`. **Results with few cases may differ:**
  * The ROR is now the classic one, with Woolf's confidence interval, as in many studies and tools. With few cases (mostly 3 or 4) the interval is narrower than before, so some combinations become signals. If a cell of the 2x2 table is empty (e.g. no other reports of the event), the limits are missing ("not estimable") and there is no signal of ROR. Use `ror_method = "fisher"` for the ROR given until now, from Fisher's exact test: it is more precise with few cases, but slower.
  * The limits of the IC are exact, no longer approximate. They change slightly (e.g. a lower limit of 0.17 instead of 0.15).
  * The column `p_value_fisher` of `disproportionality_trend()` is now `p_value`, from the method chosen in `ror_method`.
* `disproportionality_analysis()` and `disproportionality_trend()` now consider only suspect and interacting drugs by default, as `omega_analysis()`: **results may differ, because the concomitants were included**. All three have the new argument `drug_role`: use `drug_role = c("PS", "SS", "I", "C")` for the results given until now.
* `reporting_rates()` and `hierarchical_rates()` calculate the percentages on all the reports in `pids_cases`. Previously they left out the reports without a valid term (e.g. with an unknown indication), so **the percentages may be lower, mostly for the indications**. The counts do not change. For the indications, a last row, "not specified", gives the reports without a valid one.
* `snippets_install_github()` is removed: use the new `snippets_install()`, which adds the snippets included in DiAna to RStudio without an internet connection, and keeps your existing ones.
* `tailor_disproportionality_threshold()` no longer changes the table it receives: it returns a new one. Assign the result, e.g. `df <- tailor_disproportionality_threshold(df, minimum_cases = 5)`.
* `network_analysis()` needs the package IsingFit, which is no longer installed with DiAna: run `install.packages("IsingFit")` once.
* `descriptive()` describes seriousness outcomes differently. A report without any recorded outcome is not known to be non-serious, so it is no longer counted as "Non Serious". A new row, "Seriousness recorded", gives the reports that record at least one outcome, and the outcome percentages use only those reports as denominator. By default (`outcome = "each"`) there is one row per outcome type, and a report with several outcomes counts in each; `outcome = "most_severe"` gives one row per report with its most severe outcome. Reporter codes outside the standard list now appear as their own category instead of Unknown, and `num_Substances` (1, 2, 3-5, >5 substances) is included by default.
* Functions no longer write files unless asked: `descriptive()`, `new_descriptive()`, `retrieve()`, `hierarchycal_rates()` (`save_in_excel`) and `network_analysis()` (`save_plot`) save only when you pass a `file_name` or set the argument to `TRUE`. Calls that relied on the default file name now only return the results. `hierarchycal_rates()` now also returns the hierarchy as a data.table.
* `import()`, `import_MedDRA()` and `import_ATC()` assign the table in the environment they are called from (`env = parent.frame()`), instead of always in the global environment. From the console or a script nothing changes. Inside your own functions, the table is now created in the function: pass it on explicitly (e.g. `drug_data = Drug`).
* `import_MedDRA()` now reads `external_sources/meddra.csv`, which has every SOC of each PT and marks the primary one. By default it keeps only the primary SOCs, as before; the new `primary = FALSE` returns all of them. The column `def` (short SOC name) is no longer returned from this file. An existing `meddra_primary.csv` still works.
* ggplot2 is no longer attached by `library(DiAna)`. Call `library(ggplot2)` to customize plots, e.g. `render_forest(...) + theme(...)`. data.table is still attached.
* `time_to_onset_analysis()` considers only suspect and interacting drugs by default: **earlier results may differ**, because the concomitants were included. The new argument `drug_role` chooses the roles for the cases and the other reports of the drug. Cases with the drug only as concomitant were counted among the other reports of the drug; with `drug_role = c("PS", "SS", "I", "C")` they are now cases. For the other reports of the event (`nD_E`), it always uses the suspect and interacting drugs: it takes the longest time to onset of each drug (from first exposure), and then the shortest among the drugs; previously it took directly the shortest of the report. The cases and the other reports of the drug still use the longest time to onset of the drug.
* `disproportionality_analysis()` and `time_to_onset_analysis()` return the results in the order given in `drug_selected` and `reac_selected` (drugs within events), also for named groups. Previously the order depended on the data, and named groups given with `c()` were in reverse alphabetical order. **Code that picks results by row number may need updating**; the estimates do not change.
* DiAna now requires R 4.1.0 or later (it already used the `\(x)` syntax).

## New features
* `get_drugnames()` accepts several drugs, and warns if a drug is not found, instead of returning an empty table.
* `disproportionality_trend()` has the argument `minimum_cases`, for the Bonferroni correction. It was fixed to 3, which is still the default.
* `file_name` can be given with or without `.xlsx` in all the functions that save an Excel file.
* Misspelled options now give an error with the accepted values.
* `render_forest()` plots any estimate with its limits, e.g. the results of `omega_analysis()` with `index = "omega"` (and e.g. `row = "drug2"`). The signals, for the colors, and the number of cases (`D_E` or `n111`), for the size of the points, are used when present. The dashed line is at 1 for ROR, PRR and RRR, at 0 for IC and omega, and absent for other estimates unless `custom_threshold` is given. A missing column gives a clear error.

## Bug fixes
* `disproportionality_trend()` no longer gives a Bonferroni-corrected p-value of 0 when no period has enough cases, nor values above 1.
* `FAERS_quarter_specifics()` gives the MedDRA version of 26Q1, 26Q2 and 26Q3 (29.1).
* `render_forest()` sizes each point by its number of cases. All the points had the size of the first row, and were not drawn at all if the first row had 1 case.
* `render_forest()` and `render_tto()` give a color to every nested group. With more than 7 groups, the others had none.
* The results of `disproportionality_trend()`, `time_to_onset_analysis()`, `get_drugnames()` and `disproportionality_analysis(store_pids = TRUE)` are printed the first time their name is typed in the console.
* `descriptive()` also describes the groups in `list_pids` when there is no reference group, says how many reports are in both `pids_cases` and `RG` (they are counted only as cases), no longer fails if no report has a country or a reporter, and gives a clear error if there are no cases, or no other reports to compare them with.
* `disproportionality_comparison()` gives an error for impossible counts (e.g. 900 reports of the drug and 900 of the event out of 1,000, but only 10 with both). With 0 cases, the limits of the PRR and RRR are "not estimable" instead of `NaN`.
* `network_analysis()` explains when there are too few reports or terms to estimate the network.
* `retrieve()` writes the cumulative dose as "40 MG", no longer as "MG 40".
* `disproportionality_trend()` works with the other MedDRA levels (e.g. `meddra_level = "soc"`), using the `MedDRA` in your workspace. Previously it failed with "column not found".
* `disproportionality_analysis()` with `save_in_excel = TRUE` adds the extension `.xlsx` to the file name, and no longer fails with `store_pids = TRUE`: the lists of primaryids are left out of the file.
* `time_to_onset_analysis()` with `test = "AD"` gives `NA`, instead of a p-value of 1, when there are no other reports of the event or of the drug to compare the cases with.
* The ROR and IC are no longer rounded down to two decimals before looking for signals.
* `disproportionality_analysis()` keeps the drug-event pairs whose drug or event has no reports (e.g. not in the database, or not in the `restriction`), with 0 cases. Previously they disappeared without a message. The estimates of the other pairs do not change.
* Groups of drugs or events whose names end in digits are no longer merged: `list("interleukin 6" = "a", "interleukin 2" = "b")` was analyzed as a single group, "interleukin ". This affected `disproportionality_analysis()` and `time_to_onset_analysis()`. Names numbered 1, 2, ... in a row are still put in one group, because this is how R names the terms of `c("TGA" = list("a", "b"))`, but a message now says so. See `?format_input_disproportionality` to keep them separate.
* `time_to_onset_analysis()` with the default Anderson-Darling test (`test = "AD"`) now computes `D_drug` and `p_drug` by comparing the cases with the other reports of the drug. Previously it repeated the comparison with the other reports of the event, already given by `D_event` and `p_event`: **earlier results for `D_drug` and `p_drug`, and the colors of `render_tto()`, may differ**. `test = "KS"` was not affected.
* `disproportionality_analysis()`, `disproportionality_trend()` and `time_to_onset_analysis()` no longer ignore a `restriction` with a single report, or an empty one. Both silently ran on the entire database. A single report is now analyzed as requested, and an empty restriction (e.g. from a filter that matched no reports) gives an error. The default, `restriction = "none"`, still analyzes the entire database.
* `disproportionality_trend()` with `time_granularity = "quarter"` now applies `restriction` to the total number of reports, and counts each report once even when `Demo_supp` has several rows for it. Previously the totals were too high: **earlier quarterly trends may differ, mostly those with a `restriction`**. It also no longer adds a `period` column to the table passed as `demo_supp_data`. Yearly and monthly trends were not affected.
* `descriptive()` now always shows the number of reports in the row "N". It was missing (`NA`) with 1,000 or more cases and no reference group, and with a reference group round numbers were in scientific notation (e.g. `1e+05` instead of 100000).
* With `ror_method = "fisher"`, the ROR and its 95% confidence interval are now computed precisely, so they are the same in every R version. They came from `stats::fisher.test()`, whose limits can be off by about 0.1% and differ between R versions, so after rounding a limit could change in the second decimal (e.g. 41.71 instead of 41.68). Large upper limits change most.
* `render_forest()` with `point_size` or `xcoord_lims` failed with "could not find function" since ggplot2 is no longer attached by `library(DiAna)`; it now calls these ggplot2 functions explicitly.
* `render_tto()` with `nested` drew every group in the same gray and failed when `nested_colors` was given; groups now get their colors and a legend.
* `DiAna_reference()` and `FAERS_quarter_specifics()` now honor `print`: by default they print the text and return it invisibly; `print = FALSE` only returns it.
* `extractSMQ()` no longer returns an empty element named `NA` for the unused levels of the SMQ hierarchy. When the dictionary is missing it says which file and columns it expects, instead of pointing to instructions that did not exist, and it checks the columns of the file.
* `hierarchical_rates()` (formerly `hierarchycal_rates()`) works again without first running `import_MedDRA()` or `import_ATC()`, and reads each dictionary at most once. It also accepts `meddra_data`, `atc_data`, and the case tables `reac_data`, `indi_data` and `drug_data`.
* `reporting_rates()` no longer fails when there are only one or two terms to count and they are stored as text, not as factors.
* `reporting_rates()` reuses the MedDRA and ATC already loaded in your workspace instead of reading the files on every call, and gains `meddra_data` and `atc_data` arguments.
* `disproportionality_analysis()` accepts factors as `drug_selected` and `reac_selected` (e.g. a column of `Drug`), instead of failing with a join error.
* `new_descriptive(database = <quarter>)` no longer replaces `Demo`, `Drug`, `Reac`, `Indi`, `Outc` and `Ther` in your workspace with the subset of analyzed cases.
* `retrieve_pregnancy_pids()` now uses its `quarter` argument (it always imported the quarter in `FAERS_version`), and no longer overwrites seven tables in your workspace.
* `disproportionality_trend()` no longer adds a `period` column to your `Demo` table.
* `Fix_DiAna_dictionary_locally()` now works: it no longer needs an undocumented `path` variable, and it replaces the records of the corrected drugs instead of adding the corrected records next to the old ones. It gains `drug_data` and `drug_name_data` arguments.
* When an argument defaults to a table that is not in your workspace (e.g. `drug_data = Drug` without `Drug`), the error now says which table is missing and how to import it, instead of "object 'Drug' not found".
* `network_analysis()` now applies `min_frequency_term` for `entity = "reaction"` and `entity = "indication"`. Previously the filter was silently skipped, so every term entered the network: **results of earlier reaction and indication networks may differ**. Analyses are also much faster (the example went from about 140 s to 2 s).
* `network_analysis()` no longer draws an extra IsingFit plot or prints a progress bar.
* `retrieve()` no longer fails when a MedDRA table is passed as `meddra_data`, and uses only the primary ATC code when `atc_data` is given.
* `disproportionality_analysis()` and `time_to_onset_analysis()`: the check for misspelled drugs and events no longer crashes on Windows. In non-interactive sessions (scripts, R Markdown, batch jobs) it now gives a warning instead of a prompt; previously `time_to_onset_analysis()` stopped in that case.
* `setup_DiAna()` checks the quarter before creating any folder, restores the `timeout` option when it ends, and handles a canceled dialog.

## Documentation
* The help pages of `disproportionality_analysis()`, `disproportionality_trend()` and `disproportionality_comparison()` explain how Woolf's and Fisher's ROR differ when there are few cases.
* The help page of `descriptive()` describes the tests actually used (Fisher's exact test and Wilcoxon rank-sum test), and what `method` changes.
* The help pages of `time_to_onset_analysis()` and `descriptive()` explain that some p-values come from random permutations or simulations, and change slightly at each run unless `set.seed()` is used.
* The help page of `setup_DiAna()` explains that the drug dictionary downloaded is always the latest one, also for older quarters, and links to it for the manual setup.

## Dependencies
* pvda is a new dependency, for the ROR, PRR and IC. It installs three more packages: dtplyr, Rdpack and rbibutils.
* IsingFit, used only by `network_analysis()`, is now optional, and gridExtra, never used, is no longer a dependency. The packages installed with DiAna go from 134 to 97.
* DiAna no longer depends on questionr, lubridate, httr and stringr, which reduces the packages installed with it from 158 to 130 (questionr alone brought in 22, including shiny).
* `disproportionality_analysis()` and `disproportionality_trend()` compute the IC for all combinations at once, and are about a third faster on many combinations.
* 'PVomega' (formerly 'pvOmega', renamed upstream) moved from Imports to Suggests: it is needed only by `omega_analysis()`, which explains how to install it from CRAN when it is missing.

# DiAna 2.1.1
* Now interoperable with the pvOmega package for identifying potential drug-drug interactions (including a function applying it to the DiAna data model)
* Now interoperable with the PVgravID package for identifying pregnancy reports

# DiAna 2.1.0

## Breaking changes
* Download now faster because dependencies are reduced
* Included tests (coverage > 80%)
* Names of parameters are standardized across functions
* Requires the databases to be uploaded, to make clear to the user which databases are used in each function.
* Give the user the decision to whether save in excel or just keep results of descriptive and retrieve function in the environment. Necessary for testing.

## New features
* Included documented sample data and country dictionary in the package
* Added website
* Added articles/tutorials for setting up subproject and performing a disproportionality analysis on the website
* Improved documentation
* Included running examples

## Minor improvements and fixes
* `disproportionality_analysis()` and related functions are more robust: as they accept different formatting of drug_selected and event selected; they warn about unexpected drug or event terms in the input. meddra/pt_level == "custom" is deprecated as inferred from input.
* `render_forest()` function is more flexible: as it allows for changing the position of the legend. Fixed a bug in providing the colors to be shown.
*Updating descriptive to comply with the most recent version of gtsummary.
