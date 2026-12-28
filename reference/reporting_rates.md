# Reporting rates of events or substances

counts the occurrences of reactions/indications/substance for a given
set of primary IDs. Calculates % as the proportion of all the reports in
`pids_cases`, including those without a valid term (e.g. without a
specified indication).

## Usage

``` r
reporting_rates(
  pids_cases,
  entity = "reaction",
  level = if (entity == "substance") "substance" else "pt",
  drug_role = c("PS", "SS", "I", "C"),
  drug_indi = NA,
  reac_data = Reac,
  drug_data = Drug,
  indi_data = Indi,
  meddra_data = NULL,
  atc_data = NULL,
  temp_reac,
  temp_drug,
  temp_indi,
  temp_meddra,
  temp_atc
)
```

## Arguments

- pids_cases:

  Vector of primary IDs to consider for counting reactions.

- entity:

  Entity investigated. It can be one of the following:

  - *reaction*;

  - *indication*;

  - *substance*.

- level:

  The desired level for counting. For reactions and indications, a
  MedDRA level: "pt" (default), "hlt", "hlgt" or "soc". For substances,
  "substance" (default), or an ATC level: "Class1", "Class2", "Class3"
  or "Class4".

- drug_role:

  is only used for substances. By default both suspect and concomitant
  drugs are included.

- drug_indi:

  is only used for indications. By default the indications of all the
  drugs of the selected primaryids are considered, but you can specify a
  vector of drugs.

- reac_data:

  Reac dataset. Can be set to sample_Reac for testing

- drug_data:

  Drug dataset. Can be set to sample_Drug for testing

- indi_data:

  Indi dataset. Can be set to sample_Indi for testing

- meddra_data:

  MedDRA dictionary, used for the levels "hlt", "hlgt" and "soc". By
  default, `MedDRA` from your workspace if it is loaded, otherwise it is
  read with
  [`import_MedDRA()`](https://pvverse.github.io/DiAna/reference/import_MedDRA.md).

- atc_data:

  ATC classification, used for the levels "Class1" to "Class4". By
  default, `ATC` from your workspace if it is loaded, otherwise it is
  read with
  [`import_ATC()`](https://pvverse.github.io/DiAna/reference/import_ATC.md).
  Only primary ATC codes are used.

- temp_reac, temp_drug, temp_indi, temp_meddra, temp_atc:

  Deprecated: use the arguments ending in `_data`, e.g. `reac_data`.

## Value

A data.table containing counts and percentages of the investigated
entity at the specified level and in descending order. For indications,
the last row, "not specified", gives the reports without a valid
indication (for the drugs in `drug_indi`, if given), if any.

## Examples

``` r
# select only reports recording paracetamol from the sample dataset,
# and provide the most reported events (at the pt level),
# drugs, and indications (at the PT level).
pids_cases <-
reporting_rates(unique(sample_Drug[substance == "paracetamol"]$primaryid),
 "reaction", "pt",
  reac_data = sample_Reac,
  drug_data = sample_Drug, indi_data = sample_Indi
)
reporting_rates(unique(sample_Drug[substance == "paracetamol"]$primaryid),
  "indication", "pt",
  reac_data = sample_Reac,
  drug_data = sample_Drug, indi_data = sample_Indi
)
#>                                    pt
#>                                 <ord>
#>  1:                              pain
#>  2:              rheumatoid arthritis
#>  3:                         back pain
#>  4:                           anxiety
#>  5:  gastrooesophageal reflux disease
#>  6:                        depression
#>  7:                      hypertension
#>  8:               plasma cell myeloma
#>  9:                         psoriasis
#> 10:                            asthma
#> 11:          type 2 diabetes mellitus
#> 12:                     premedication
#> 13:                          covid-19
#> 14:             psoriatic arthropathy
#> 15:                affective disorder
#> 16:                psychotic disorder
#> 17:           intentional self-injury
#> 18:                 candida infection
#> 19:              ill-defined disorder
#> 20: low density lipoprotein increased
#> 21:              abdominal pain upper
#> 22:                     muscle spasms
#> 23:                         neuralgia
#> 24:                 breakthrough pain
#> 25:                          migraine
#> 26:                          insomnia
#> 27:      systemic lupus erythematosus
#> 28:                      chemotherapy
#> 29:                  hypersensitivity
#> 30:                     contraception
#> 31:          mucopolysaccharidosis vi
#> 32:         chronic myeloid leukaemia
#> 33:                multiple sclerosis
#> 34:             oral fungal infection
#> 35:               atrial fibrillation
#> 36:                postoperative care
#> 37:        cardiac failure congestive
#> 38:                          cachexia
#> 39:                       tonsillitis
#> 40:                         dyspepsia
#> 41:                              gout
#> 42:                calcium deficiency
#> 43:              vitamin d deficiency
#> 44:                  blood phosphorus
#> 45:                     renal failure
#> 46:                           anaemia
#> 47:                        leukopenia
#> 48:                   crohn's disease
#> 49:             infection prophylaxis
#> 50:        essential thrombocythaemia
#> 51:  immunodeficiency common variable
#> 52:           acute myeloid leukaemia
#> 53:              pancreatic carcinoma
#> 54:            influenza like illness
#> 55:                           pyrexia
#> 56:                            chills
#> 57:                         infection
#> 58:           blood pressure abnormal
#> 59:                      renal injury
#> 60:        blood cholesterol abnormal
#> 61:                  cardiac disorder
#> 62:                             cough
#> 63:                       rhinorrhoea
#> 64:       upper-airway cough syndrome
#> 65:                   fabry's disease
#> 66:                colitis ulcerative
#> 67:             covid-19 immunisation
#> 68:                     not specified
#>                                    pt
#>                                 <ord>
#>                                          label_pt  N_pt
#>                                            <char> <int>
#>  1:                             pain (13.73%) [7]     7
#>  2:              rheumatoid arthritis (5.88%) [3]     3
#>  3:                         back pain (5.88%) [3]     3
#>  4:                           anxiety (5.88%) [3]     3
#>  5:  gastrooesophageal reflux disease (5.88%) [3]     3
#>  6:                        depression (5.88%) [3]     3
#>  7:                      hypertension (3.92%) [2]     2
#>  8:               plasma cell myeloma (3.92%) [2]     2
#>  9:                         psoriasis (3.92%) [2]     2
#> 10:                            asthma (3.92%) [2]     2
#> 11:          type 2 diabetes mellitus (3.92%) [2]     2
#> 12:                     premedication (3.92%) [2]     2
#> 13:                          covid-19 (3.92%) [2]     2
#> 14:             psoriatic arthropathy (3.92%) [2]     2
#> 15:                affective disorder (1.96%) [1]     1
#> 16:                psychotic disorder (1.96%) [1]     1
#> 17:           intentional self-injury (1.96%) [1]     1
#> 18:                 candida infection (1.96%) [1]     1
#> 19:              ill-defined disorder (1.96%) [1]     1
#> 20: low density lipoprotein increased (1.96%) [1]     1
#> 21:              abdominal pain upper (1.96%) [1]     1
#> 22:                     muscle spasms (1.96%) [1]     1
#> 23:                         neuralgia (1.96%) [1]     1
#> 24:                 breakthrough pain (1.96%) [1]     1
#> 25:                          migraine (1.96%) [1]     1
#> 26:                          insomnia (1.96%) [1]     1
#> 27:      systemic lupus erythematosus (1.96%) [1]     1
#> 28:                      chemotherapy (1.96%) [1]     1
#> 29:                  hypersensitivity (1.96%) [1]     1
#> 30:                     contraception (1.96%) [1]     1
#> 31:          mucopolysaccharidosis vi (1.96%) [1]     1
#> 32:         chronic myeloid leukaemia (1.96%) [1]     1
#> 33:                multiple sclerosis (1.96%) [1]     1
#> 34:             oral fungal infection (1.96%) [1]     1
#> 35:               atrial fibrillation (1.96%) [1]     1
#> 36:                postoperative care (1.96%) [1]     1
#> 37:        cardiac failure congestive (1.96%) [1]     1
#> 38:                          cachexia (1.96%) [1]     1
#> 39:                       tonsillitis (1.96%) [1]     1
#> 40:                         dyspepsia (1.96%) [1]     1
#> 41:                              gout (1.96%) [1]     1
#> 42:                calcium deficiency (1.96%) [1]     1
#> 43:              vitamin d deficiency (1.96%) [1]     1
#> 44:                  blood phosphorus (1.96%) [1]     1
#> 45:                     renal failure (1.96%) [1]     1
#> 46:                           anaemia (1.96%) [1]     1
#> 47:                        leukopenia (1.96%) [1]     1
#> 48:                   crohn's disease (1.96%) [1]     1
#> 49:             infection prophylaxis (1.96%) [1]     1
#> 50:        essential thrombocythaemia (1.96%) [1]     1
#> 51:  immunodeficiency common variable (1.96%) [1]     1
#> 52:           acute myeloid leukaemia (1.96%) [1]     1
#> 53:              pancreatic carcinoma (1.96%) [1]     1
#> 54:            influenza like illness (1.96%) [1]     1
#> 55:                           pyrexia (1.96%) [1]     1
#> 56:                            chills (1.96%) [1]     1
#> 57:                         infection (1.96%) [1]     1
#> 58:           blood pressure abnormal (1.96%) [1]     1
#> 59:                      renal injury (1.96%) [1]     1
#> 60:        blood cholesterol abnormal (1.96%) [1]     1
#> 61:                  cardiac disorder (1.96%) [1]     1
#> 62:                             cough (1.96%) [1]     1
#> 63:                       rhinorrhoea (1.96%) [1]     1
#> 64:       upper-airway cough syndrome (1.96%) [1]     1
#> 65:                   fabry's disease (1.96%) [1]     1
#> 66:                colitis ulcerative (1.96%) [1]     1
#> 67:             covid-19 immunisation (1.96%) [1]     1
#> 68:                   not specified (23.53%) [12]    12
#>                                          label_pt  N_pt
#>                                            <char> <int>
reporting_rates(unique(sample_Drug[substance == "paracetamol"]$primaryid),
  entity = "substance",
  reac_data = sample_Reac, drug_data = sample_Drug,
  indi_data = sample_Indi
)
#>                 substance                    label_substance N_substance
#>                    <fctr>                             <char>       <int>
#>   1:          paracetamol            paracetamol (100%) [51]          51
#>   2:            oxycodone            oxycodone (31.37%) [16]          16
#>   3:          hydrocodone          hydrocodone (25.49%) [13]          13
#>   4: acetylsalicylic acid acetylsalicylic acid (19.61%) [10]          10
#>   5:           salbutamol            salbutamol (17.65%) [9]           9
#>  ---                                                                    
#> 264:            enalapril              enalapril (1.96%) [1]           1
#> 265:            aciclovir              aciclovir (1.96%) [1]           1
#> 266:           nifedipine             nifedipine (1.96%) [1]           1
#> 267:         upadacitinib           upadacitinib (1.96%) [1]           1
#> 268:     covid-19 vaccine       covid-19 vaccine (1.96%) [1]           1
```
