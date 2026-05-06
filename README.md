# Uganda Land Titling Impact Evaluation — Baseline Data Analysis
## README

---

## Project Overview

This project replicates and extends the baseline analysis of the 
Uganda Land Titling Impact Evaluation (UGA_2015_LTIE-BL_v01_M), 
a World Bank DIME study assessing the impact of a systematic land 
registration program in rural Western and Eastern Uganda.

**Principal Investigators (original study):**
- Markus Goldstein (World Bank)
- Christopher Udry (Northwestern University)
- Michael O'Sullivan (World Bank)
- Joao Montalvao (World Bank)
- James Habyarimana (Georgetown University)

**Author of this replication and extension:**
Jean-Eude GBADA
jeaneudes.gbada@gmail.com

**Date:** April 2026

---

## Data Source

The data used in this project is publicly available on the 
World Bank Microdata Library :

- **Reference ID :** UGA_2015_LTIE-BL_v01_M
- **DOI :** https://doi.org/10.48529/y24f-9s96
- **URL :** https://microdata.worldbank.org/index.php/catalog/4532
- **Collection :** Impact Evaluation Surveys
- **Survey date :** July–September 2015
- **Published :** June 2022

**Citation :**
Goldstein, M., O'Sullivan, M., Montalvao, J., Udry, C., & 
Habyarimana, J. (2022). Uganda - Land Titling Impact Evaluation 
- Baseline Survey 2015 (UGA_2015_LTIE-BL_v01_M). World Bank 
Microdata Library. https://doi.org/10.48529/y24f-9s96

---

## Important Note on Treatment Assignment

The randomization in this study was conducted at the parish level 
across 150 parishes in nine districts of Western and Eastern Uganda. 
**The treatment assignment variable was not included in the public 
data release**, consistent with standard World Bank anonymization 
practice for RCT datasets.

As a result, this analysis is limited to descriptive and 
correlational work on the baseline data. Causal impact estimation 
requires the treatment assignment file, which is available upon 
direct request to the principal investigators :

- Michael O'Sullivan : mosullivan@worldbank.org
- Joao Montalvao : jmontalvao@worldbank.org

---

## Data Structure

The dataset contains 26 files across four levels of observation :

| Level | Key files | Observations |
|---|---|---|
| Household | cedp_bs_0_cover_2015 | 2,995 |
| Individual | cedp_bs_1_hhroster_2015 | 22,079 |
| Parcel | cedp_bs_9_parcdet_2015 | 9,558 |
| Plot | cedp_bs_4b_plotroster_2015 | 15,313 |
| Crop | cedp_bs_5_crops_season1_2015 | 27,621 |
| Community | community_bl2015_public_release | 599 |

**Geographic coverage :**
- 9 districts across Western and Eastern Uganda
- 150 parishes (randomization unit)
- 599 villages
- 2,995 households (5 per village)

---