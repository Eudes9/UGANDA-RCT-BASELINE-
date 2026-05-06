* ══════════════════════════════════════════════════════
* UGANDA LAND TITLING IE — BASELINE ANALYSIS
* Author: Jean-eude 
* Date: April 2026
* Purpose: DIME RA application sample code
* ══════════════════════════════════════════════════════

* ── SETUP ───────────────────────────────────────────
clear all
set more off
global data    "C:\Users\jeane\Documents\RCT world bank project\UGA_2015_LTIE-BL_v01_M_CSV\data"
global output  "C:\Users\jeane\Documents\RCT world bank project\UGA_2015_LTIE-BL_v01_M_CSV\output"


cap log close
log using "$output/baseline_analysis.log", replace text
* ── 1. IMPORT AND MERGE ─────────────────────────────

* Cover file (identifiers)
import delimited "$data/cedp_bs_0_cover_2015.csv", ///
    clear varnames(1)
save "$data/cover.dta", replace

* Parcel details (main outcomes)
import delimited "$data/cedp_bs_9_parcdet_2015.csv", ///
    clear varnames(1)
save "$data/parcels.dta", replace

* Land rights (tenure security)
import delimited "$data/cedp_bs_10_landrights_2015.csv", ///
    clear varnames(1)
save "$data/landrights.dta", replace

* Conflicts
import delimited "$data/cedp_bs_11_conflicts_2015.csv", ///
    clear varnames(1)
save "$data/conflicts.dta", replace

* Household roster (controls)
import delimited "$data/cedp_bs_1_hhroster_2015.csv", ///
    clear varnames(1)
save "$data/roster.dta", replace

* Output season 1 (productivity)
import delimited "$data/cedp_bs_6_output_season1_2015.csv", ///
    clear varnames(1)
save "$data/output.dta", replace

* Credit male
import delimited "$data/cedp_bs_17_credit_male_2015.csv", ///
    clear varnames(1)
save "$data/credit_male.dta", replace

* ══════════════════════════════════════════════════════
* HOUSEHOLD CONTROLS CONSTRUCTION
* All variables from cedp_bs_1_hhroster_2015.csv
* and cedp_bs_9_parcdet_2015.csv
* ══════════════════════════════════════════════════════

* ── STEP 1 : Import roster ──────────────────────────
import delimited "$data/cedp_bs_1_hhroster_2015.csv", ///
    clear varnames(1)

* Check key variables available
describe
codebook q3_relation q2_gender q4_age_years ///
         q16_read q16_write q21_adultattend q22_adultmaxgrade

* ── STEP 2 : Head of household characteristics ──────
* Isolate head (relation == 1)
gen     head      = (q3_relation == 1)
gen     spouse    = (q3_relation == 2)

* Head's age
gen     head_age  = q4_age_years if head == 1

* Female headed household
gen     head_female = (q2_gender == 2) if head == 1

* Head reads and writes
gen     head_reads  = (q16_read  == 1) if head == 1
gen     head_writes = (q16_write == 1) if head == 1
gen     head_literate = (head_reads == 1 & head_writes == 1) ///
            if head == 1

* Head has at least primary education
* q22_adultmaxgrade : 1=some P1, 2=P1...8=P7, 9=S1...
* At least primary = completed P7 or above = code >= 8
gen     head_primary = (q22_adultmaxgrade >= 8 & ///
                        q22_adultmaxgrade != .) if head == 1

* ── STEP 3 : Marriage with legal certificate ────────
* From Section 19 (female spouse) — q1_marriage
* 4=Religious, 5=Civil marriage = legal certificate
* We need to import marriage file separately
* For now use roster: spouse present = married couple
gen     has_spouse = (q3_relation == 2)

* ── STEP 4 : Household demographic composition ──────
* Male children age <= 14
gen     male_child14   = (q2_gender == 1 & ///
                          q4_age_years <= 14 & ///
                          q3_relation >= 3)

* Female children age <= 14
gen     female_child14 = (q2_gender == 2 & ///
                          q4_age_years <= 14 & ///
                          q3_relation >= 3)

* Adult male age 15-60
gen     adult_male     = (q2_gender == 1 & ///
                          q4_age_years >= 15 & ///
                          q4_age_years <= 60)

* Adult female age 15-60
gen     adult_female   = (q2_gender == 2 & ///
                          q4_age_years >= 15 & ///
                          q4_age_years <= 60)

* Male age 60+
gen     male_old       = (q2_gender == 1 & ///
                          q4_age_years > 60 & ///
                          q4_age_years != .)

* Female age 60+
gen     female_old     = (q2_gender == 2 & ///
                          q4_age_years > 60 & ///
                          q4_age_years != .)

* ══════════════════════════════════════════════════════
* STEP 6 : CLEAN ROSTER AND COLLAPSE TO HOUSEHOLD LEVEL
* ══════════════════════════════════════════════════════

use "$data/roster.dta", clear

* Regenerate key variables
gen head   = (q3_relation == 1)
gen spouse = (q3_relation == 2)

* ── Fix 1 : Replace -99 with extended missing ───────
replace q4_age_years = .d if q4_age_years == -99

* ── Fix 2 : Suspicious age for heads ────────────────
replace q4_age_years = . if head == 1 & q4_age_years < 15

* ── Fix 3 : Drop 20 HHs with two heads ──────────────
* NOTE : 20 households have two members coded as household head.
* These households are dropped from the analysis (n=20, 0.67% of sample).
* Robustness checks including these households available upon request.
bysort hh_id: egen n_heads = sum(head)
bysort hh_id: egen max_heads = max(n_heads)
drop if max_heads > 1

* Verify
drop n_heads max_heads
bysort hh_id: egen n_heads = sum(head)
bysort hh_id: gen first_obs = (_n == 1)
tab n_heads if first_obs == 1

* ── Fix 4 : 26 HHs with zero heads ──────────────────
* Assign head to oldest male, or oldest female if no male

* Rank members by age descending within HH
bysort hh_id (q4_age_years): gen age_rank = _N - _n + 1

* Find oldest male in zero-head HHs
bysort hh_id: egen oldest_male_rank = min(age_rank) ///
    if n_heads == 0 & q2_gender == 1

* Assign head to oldest male
replace head = 1 if n_heads == 0 & ///
    q2_gender == 1 & age_rank == oldest_male_rank

* For HHs still with no head (no males) assign oldest female
drop n_heads
bysort hh_id: egen n_heads = sum(head)

bysort hh_id: egen oldest_female_rank = min(age_rank) ///
    if n_heads == 0 & q2_gender == 2

replace head = 1 if n_heads == 0 & ///
    q2_gender == 2 & age_rank == oldest_female_rank

* ── Final verification ───────────────────────────────
drop n_heads first_obs
bysort hh_id: egen n_heads = sum(head)
bysort hh_id: gen first_obs = (_n == 1)

* At household level — should show all 1s
tab n_heads if first_obs == 1

* ── Generate head characteristics ────────────────────
gen head_age      = q4_age_years       if head == 1
gen head_female   = (q2_gender == 2)   if head == 1
gen head_reads    = (q16_read  == 1)   if head == 1
gen head_writes   = (q16_write == 1)   if head == 1
gen head_literate = (head_reads == 1 & head_writes == 1) ///
                    if head == 1
gen head_primary  = (q22_adultmaxgrade >= 8 & ///
                     q22_adultmaxgrade != .) if head == 1

* NOTE : head_female has near-zero variance (0.2%) by sampling design.
* The survey required husband-wife pairs for inclusion.
* Retained for completeness but excluded from regression controls.
label var head_female "Female headed HH (near-zero by sampling design)"

* ── Generate demographic composition variables ───────
gen male_child14   = (q2_gender == 1 & ///
                      q4_age_years <= 14 & q3_relation >= 3)
gen female_child14 = (q2_gender == 2 & ///
                      q4_age_years <= 14 & q3_relation >= 3)
gen adult_male     = (q2_gender == 1 & ///
                      q4_age_years >= 15 & q4_age_years <= 60)
gen adult_female   = (q2_gender == 2 & ///
                      q4_age_years >= 15 & q4_age_years <= 60)
gen male_old       = (q2_gender == 1 & ///
                      q4_age_years > 60 & q4_age_years != .)
gen female_old     = (q2_gender == 2 & ///
                      q4_age_years > 60 & q4_age_years != .)
gen has_spouse     = (q3_relation == 2)

* ── Save head-level variables ────────────────────────
preserve
    keep if head == 1
    duplicates drop hh_id, force
    keep hh_id head_age head_female head_literate ///
         head_primary head_reads head_writes
    save "$data/temp_head.dta", replace
restore

* ── Collapse counts to household level ───────────────
collapse ///
    (sum)   n_male_child14   = male_child14   ///
    (sum)   n_female_child14 = female_child14 ///
    (sum)   n_adult_male     = adult_male     ///
    (sum)   n_adult_female   = adult_female   ///
    (sum)   n_male_old       = male_old       ///
    (sum)   n_female_old     = female_old     ///
    (max)   married          = has_spouse     ///
    (count) hh_size          = q3_relation    ///
    , by(hh_id)

* ── Merge head-level variables back ──────────────────
merge 1:1 hh_id using "$data/temp_head.dta", ///
    keep(1 3) nogen

* ── Labels ───────────────────────────────────────────
label var head_age         "Head's age (years)"
label var head_female      "Female headed HH (near-zero by sampling design)"
label var head_literate    "Head reads and writes"
label var head_primary     "Head has at least primary education"
label var married          "Married couple present in HH"
label var n_male_child14   "No. of male children age 14 and under"
label var n_female_child14 "No. of female children age 14 and under"
label var n_adult_male     "No. of adult males age 15-60"
label var n_adult_female   "No. of adult females age 15-60"
label var n_male_old       "No. of male members age 60 and above"
label var n_female_old     "No. of female members age 60 and above"
label var hh_size          "Household size"

* ── Final missing check ──────────────────────────────
* head_age should now have very few missing
count if missing(head_age)

save "$data/hh_controls.dta", replace

* ── STEP 6 : Add legal marriage certificate ─────────
* From cedp_bs_19_marriage_female_2015.csv
* q1_marriage : 4=Religious, 5=Civil (legal certificate)
import delimited "$data/cedp_bs_19_marriage_female_2015.csv", ///
    clear varnames(1)

gen legal_marriage = (q1_marriage_4 == 1 | q1_marriage_5 == 1)
label var legal_marriage "Married couple with legal marriage certificate"

keep hh_id legal_marriage
merge 1:1 hh_id using "$data/hh_controls.dta", ///
    keep(2 3) nogen

save "$data/hh_controls.dta", replace

* ── STEP 7 : Land holdings in hectares ──────────────
* NOTE : 22 households (0.7%) report land holdings above 20 ha,
* including two extreme values (245 ha and 170 ha) likely due to
* data entry errors.
* From cedp_bs_9_parcdet_2015.csv
* q6_size_fig is in acres — convert to hectares (x 0.404686)
import delimited "$data/cedp_bs_9_parcdet_2015.csv", ///
    clear varnames(1)

* Keep only owned parcels (not rented in)
keep if q1_rented == 0

* Replace Don't know (-99) with extended missing .d
replace q6_size_fig = .d if q6_size_fig == -99

* Document how many Don't know
count if q6_size_fig == .d

* Convert parcel size to hectares
* q6_size : 1=Acres, 2=Square meters, 5=Other
gen parcel_ha = .
replace parcel_ha = q6_size_fig * 0.404686 ///
    if q6_size == 1                          // acres to ha
replace parcel_ha = q6_size_fig / 10000     ///
    if q6_size == 2                          // sqm to ha

* Total land holdings per household
* 1. Create a dummy variable for counting
gen n_parcels_count = 1

* 2. Run the collapse
collapse (sum) land_ha = parcel_ha ///
         (sum) n_parcels = n_parcels_count ///
         , by(hh_id)

label var land_ha   "Total land holdings (hectares)"
label var n_parcels "Number of parcels owned"

* Merge into controls
merge 1:1 hh_id using "$data/hh_controls.dta", ///
    keep(2 3) nogen
* Fix the missing values created by the merge for landless households
replace land_ha = 0 if missing(land_ha)
replace n_parcels = 0 if missing(n_parcels)
save "$data/hh_controls.dta", replace

* ── STEP 8 : FINAL CHECK ────────────────────────────
use "$data/hh_controls.dta", clear

* NOTE : head_female has near-zero variance (0.2%) by sampling design.
* The survey required husband-wife pairs for inclusion,
* meaning almost all household heads are male by construction.
* We retain the variable for completeness but do not use it
* as a regression control due to lack of variation.
* Gender analysis uses female SPOUSE outcomes instead
* (Sections 21-24 of the questionnaire).

* Summary of all controls
estpost summarize ///
    head_age head_female married legal_marriage ///
    head_primary head_literate ///
    n_male_child14 n_female_child14 ///
    n_adult_male n_adult_female ///
    n_male_old n_female_old ///
    land_ha n_parcels hh_size

esttab using "$output/table_hh_controls.tex", ///
    cells("mean(fmt(3)) sd(fmt(3)) min(fmt(2)) max(fmt(2)) count(fmt(0))") ///
    label title("Household Controls --- Summary Statistics") ///
    collabels("Mean" "Std. Dev." "Min" "Max" "N") ///
    booktabs nonumber nomtitle ///
    replace
	
* Check missing values
misstable summarize ///
    head_age head_female married legal_marriage ///
    head_primary head_literate land_ha
	
	
	
* ══════════════════════════════════════════════════════
* SECTION 2 : PARCEL-LEVEL ANALYTICAL DATASET
* Inputs : parcels.dta, cover.dta, landrights.dta,
*          conflicts.dta, hh_controls.dta
* ══════════════════════════════════════════════════════

* ── STEP 1 : Check conflicts file structure ──────────
use "$data/conflicts.dta", clear
duplicates report hh_id parcel_id

* ── STEP 2 : Build parcel dataset ────────────────────
use "$data/parcels.dta", clear

* Merge geography from cover
merge m:1 hh_id using "$data/cover.dta", ///
    keep(1 3) nogen ///
    keepusing(region district parish_ec village_ec)

	
	
* Merge land rights (Section 10)
merge 1:1 hh_id parcel_id using "$data/landrights.dta", ///
    keep(1 3) nogen
* NOTE : 2,284 parcels (23.9%) have no land rights data
* because Section 10 excludes rented-in parcels by design
* (enumerator instruction : "All parcels except the rented in ones")
	
	
* Merge conflicts (Section 11)
merge 1:1 hh_id parcel_id using "$data/conflicts.dta", ///
    keep(1 3) nogen

* NOTE : 15 parcels (0.16%) belong to households dropped
* during roster cleaning (two-head households).
* These observations have missing household controls
* and will be excluded from regression analysis.	
* Merge household controls
merge m:1 hh_id using "$data/hh_controls.dta", ///
    keep(3) nogen

* Check result
count
describe

* ── STEP 3 : Construct variables ─────────────────────

* --- Tenure security index --------------------------
* q2_empty_lose : risk if left fallow (1-5)
* q3_disagreem  : likelihood of dispute (1-5)
* Standardize then invert — higher = more secure

foreach var of varlist q2_empty_lose q3_disagreem {
    egen `var'_z = std(`var')
}

gen sec_fallow   = -q2_empty_lose_z
gen sec_nodisput = -q3_disagreem_z

egen tenure_sec_index = rowmean(sec_fallow sec_nodisput)
label var tenure_sec_index "Tenure security index (higher=more secure)"

* --- Land documentation ------------------------------
gen has_doc   = (q6_docown == 1)
gen has_title = (q7_typedoc_1 == 1)
label var has_doc   "Has any land ownership document"
label var has_title "Has certificate of title"

tab has_doc has_title, missing

* --- Conflict variables ------------------------------
gen conflict_ever       = (q5_disputes == 1)
gen conflict_recent     = (q5_disputes == 1 & q6_year >= 2010)
gen conflict_unresolved = (q5_disputes == 1 & q10_resolved == 0)

label var conflict_ever       "Ever had land dispute on this parcel"
label var conflict_recent     "Land dispute since 2010"
label var conflict_unresolved "Unresolved land dispute"

* --- Parcel size in hectares -------------------------
replace q6_size_fig = .d if q6_size_fig == -99

gen parcel_ha = .
replace parcel_ha = q6_size_fig * 0.404686 if q6_size == 1
replace parcel_ha = q6_size_fig / 10000    if q6_size == 2
gen far_parcel = (q10_min >= 4)

ssc install winsor2, replace
winsor2 parcel_ha, cuts(1 99) replace
label var parcel_ha "Parcel size (hectares, winsorized p1-p99)"

gen good_soil  = (q10_soil_qualit <= 2)
gen has_trees = (q16_trees == 1)
gen fallow_rec = (q19_fallow != 3 & !missing(q19_fallow))
gen irrigated = (q5_water1 == 1)

label var good_soil  "Good or excellent soil quality"
label var has_trees  "Parcel has trees"
label var fallow_rec "Parcel left fallow recently"
label var irrigated  "Parcel uses irrigation"
label var far_parcel "Parcel more than 30 min from homestead"

* --- Tenure system -----------------------------------
gen mailo     = (q1_tenuresyst == 3)
gen freehold  = (q1_tenuresyst == 1)
gen customary = (q1_tenuresyst == 4)

label var mailo     "Mailo tenure"
label var freehold  "Freehold tenure"
label var customary "Customary tenure"

tab q1_tenuresyst

* NOTE : 2,232 parcels (23.4%) have missing tenure security index.
* These are rented-in parcels excluded from Section 11 by design
* (enumerator instruction : "All parcels except the rented in ones").
* Regression sample for tenure security outcomes = 7,311 parcels.

* --- Years possessed --------------------------------
replace q5_adq_year = .d if q5_adq_year == 99
replace q5_adq_year = .d if q5_adq_year == 999
gen years_possessed = 2015 - q5_adq_year
replace years_possessed = . if years_possessed < 0
replace years_possessed = . if years_possessed > 100
label var years_possessed "Number of years parcel possessed"

* --- Acquisition mode --------------------------------
gen acquired_purchase = (q4_acq_1  == 1)
gen acquired_inherit  = (q4_acq_2  == 1 | q4_acq_3 == 1)
gen acquired_gift     = (q4_acq_4  == 1 | q4_acq_5 == 1)
gen acquired_other    = (q4_acq_7  == 1 | q4_acq_96 == 1)

label var acquired_purchase "Parcel was purchased"
label var acquired_inherit  "Parcel was inherited"
label var acquired_gift     "Parcel received as gift"
label var acquired_other    "Parcel acquired through other means"
* --- Village size ------------------------------------
preserve
    use "$data/cover.dta", clear
    bysort village_ec: gen n_hh_village = _N
    keep village_ec n_hh_village
    duplicates drop village_ec, force
    save "$data/village_size.dta", replace
restore
merge m:1 village_ec using "$data/village_size.dta", ///
    keep(1 3) nogen
label var n_hh_village "Number of households in village"

* ── STEP 4 : Summary statistics ──────────────────────
estpost summarize ///
    tenure_sec_index has_doc has_title ///
    conflict_ever conflict_recent conflict_unresolved ///
    parcel_ha years_possessed ///
    acquired_purchase acquired_inherit ///
    acquired_gift acquired_other ///
    good_soil has_trees fallow_rec ///
    irrigated mailo freehold customary far_parcel ///
    n_parcels n_hh_village

esttab using "$output/table_parcel_chars.tex", ///
    cells("mean(fmt(3)) sd(fmt(3)) min(fmt(2)) max(fmt(2)) count(fmt(0))") ///
    label title("Parcel Characteristics --- Summary Statistics") ///
    collabels("Mean" "Std. Dev." "Min" "Max" "N") ///
    booktabs nonumber nomtitle ///
    replace
save "$data/analytical_parcel.dta", replace
	

* ══════════════════════════════════════════════════════
* SECTION 3 : DESCRIPTIVE STATISTICS BY REGION
* Table 1 — Summary statistics disaggregated by region
* Region 1 = Eastern Uganda
* Region 2 = Western Uganda
* ══════════════════════════════════════════════════════

use "$data/analytical_parcel.dta", clear

* Verify region distribution
tab region

* ── Household level variables ────────────────────────
* Need to collapse to HH level first for HH characteristics
* then merge back — or use m:1 variables directly

eststo clear

* ── Full sample ──────────────────────────────────────
eststo overall: quietly estpost summarize ///
    tenure_sec_index has_doc has_title ///
    conflict_ever conflict_recent conflict_unresolved ///
    parcel_ha years_possessed ///
    acquired_purchase acquired_inherit ///
    acquired_gift acquired_other ///
    good_soil has_trees fallow_rec ///
    irrigated freehold customary far_parcel ///
    head_age married legal_marriage ///
    head_primary head_literate ///
    n_male_child14 n_female_child14 ///
    n_adult_male n_adult_female ///
    n_male_old n_female_old ///
    land_ha n_parcels hh_size

* ── Western Uganda (region == 2) ─────────────────────
eststo west: quietly estpost summarize ///
    tenure_sec_index has_doc has_title ///
    conflict_ever conflict_recent conflict_unresolved ///
    parcel_ha years_possessed ///
    acquired_purchase acquired_inherit ///
    acquired_gift acquired_other ///
    good_soil has_trees fallow_rec ///
    irrigated freehold customary far_parcel ///
    head_age married legal_marriage ///
    head_primary head_literate ///
    n_male_child14 n_female_child14 ///
    n_adult_male n_adult_female ///
    n_male_old n_female_old ///
    land_ha n_parcels hh_size ///
    if region == 2

* ── Eastern Uganda (region == 1) ─────────────────────
eststo east: quietly estpost summarize ///
    tenure_sec_index has_doc has_title ///
    conflict_ever conflict_recent conflict_unresolved ///
    parcel_ha years_possessed ///
    acquired_purchase acquired_inherit ///
    acquired_gift acquired_other ///
    good_soil has_trees fallow_rec ///
    irrigated freehold customary far_parcel ///
    head_age married legal_marriage ///
    head_primary head_literate ///
    n_male_child14 n_female_child14 ///
    n_adult_male n_adult_female ///
    n_male_old n_female_old ///
    land_ha n_parcels hh_size ///
    if region == 1

* ── T-test for difference between regions ────────────
* Add p-value column showing significance of East vs West difference
eststo diff: quietly estpost ttest ///
    tenure_sec_index has_doc has_title ///
    conflict_ever conflict_recent ///
    parcel_ha good_soil has_trees ///
    head_age head_literate land_ha ///
    , by(region)

* ── Export to LaTeX ──────────────────────────────────
esttab overall west east diff ///
    using "$output/table1_descriptive.tex", ///
    cells("mean(fmt(3)) sd(fmt(2))") ///
    label ///
    title("Table 1: Summary Statistics by Region") ///
    mtitles("Full Sample" "Western Uganda" ///
            "Eastern Uganda" "Difference") ///
    booktabs nonumber ///
    note("Standard deviations in parentheses. " ///
         "Difference column reports p-value of t-test " ///
         "of equality between Eastern and Western Uganda.") ///
    replace

* ── Quick check ──────────────────────────────────────
* Observations per region
tab region
count if region == 1
count if region == 2
	

* ══════════════════════════════════════════════════════
* SECTION 4 : DETERMINANTS OF TENURE SECURITY
* NOTE : Descriptive regressions — no causal identification
* Clustered standard errors at parish level throughout
* ══════════════════════════════════════════════════════

use "$data/analytical_parcel.dta", clear

* Define control globals for clarity and reproducibility
* Initialize the global with the first few variables
global parcel_controls "parcel_ha years_possessed acquired_purchase"

* Add more variables to the existing global (concatenation)
global parcel_controls "$parcel_controls acquired_inherit acquired_gift"
global parcel_controls "$parcel_controls good_soil has_trees fallow_rec"
global parcel_controls "$parcel_controls irrigated far_parcel"

global hh_controls "head_age married legal_marriage head_primary head_literate"

* Add household composition (labor/dependents)
global hh_controls "$hh_controls n_male_child14 n_female_child14 n_adult_male n_adult_female"

* Add wealth/land assets
global hh_controls "$hh_controls land_ha n_parcels"

* ── Model 1 : Baseline — documentation only ─────────
regress tenure_sec_index ///
    has_doc has_title ///
    i.district, ///
    cluster(parish_ec)
eststo model1

* Controlling for household characteristics and district fixed effects,
* possession of land-related documentation is positively and significantly
* associated with perceived tenure security. The magnitude decreases relative
* to the baseline specification but remains statistically significant,
* suggesting a robust relationship. In contrast, formal land titles show no
* statistically significant association with tenure security across specifications.

* ── Model 2 : Add household controls ────────────────
regress tenure_sec_index ///
    has_doc has_title ///
    $hh_controls ///
    i.district, ///
    cluster(parish_ec)
eststo model2

* The positive association between land documentation and perceived tenure
* security weakens and becomes only marginally significant once detailed
* land and parcel characteristics are included, suggesting that earlier
* estimates may partly reflect underlying land attributes and tenure history.
* There is consistently no evidence that formal land titles are associated
* with perceived tenure security.
* ── Model 3 : Add parcel controls ───────────────────
regress tenure_sec_index ///
    has_doc has_title ///
    $hh_controls ///
    $parcel_controls ///
    i.district, ///
    cluster(parish_ec)
eststo model3

*Allowing the effect of documentation to vary by tenure regime yields no statistically significant evidence of *heterogeneity. While point estimates suggest smaller effects in freehold and customary systems relative to the *baseline category, these differences are not precisely estimated. Overall, the association between documentation *and perceived tenure security remains sensitive to specification and is estimated with limited precision in this *fully interacted model.
* ── Model 4 : Heterogeneous effects by tenure system ─
regress tenure_sec_index ///
    has_doc has_title ///
    freehold customary ///
    c.has_doc#c.freehold ///
    c.has_doc#c.customary ///
    $hh_controls ///
    $parcel_controls ///
    i.district, ///
    cluster(parish_ec)
eststo model4
*Once a rich set of household, land, and parcel characteristics is included, the association between land *documentation and perceived tenure security becomes small and statistically insignificant. Moreover, there is no *evidence that this relationship varies with marital legal status. Across all specifications, formal land titles *remain uncorrelated with perceived tenure security. Overall, the results suggest that observed differences in *tenure security are more closely related to land characteristics and tenure history than to formal documentation *status.

* ── Model 5 : Heterogeneous effects by gender ────────
* NOTE : head_female near-zero variance by sampling design
* Use legal_marriage as proxy for bargaining power instead
regress tenure_sec_index ///
    has_doc has_title ///
    legal_marriage ///
    c.has_doc#c.legal_marriage ///
    $hh_controls ///
    $parcel_controls ///
    i.district, ///
    cluster(parish_ec)
eststo model5

* ── Export to LaTeX ──────────────────────────────────
esttab model1 model2 model3 model4 model5 ///
    using "$output/table2_tenure_security.tex", ///
    se star(* 0.10 ** 0.05 *** 0.01) ///
    label ///
    title("Table 2: Correlates of Tenure Security") ///
    mtitles("Doc only" "HH controls" ///
            "Full controls" "Tenure het." "Marriage het.") ///
    booktabs nonumber ///
    keep(has_doc has_title legal_marriage ///
         c.has_doc#c.freehold ///
         c.has_doc#c.customary ///
         c.has_doc#c.legal_marriage ///
         head_age head_literate head_primary ///
         parcel_ha fallow_rec has_trees) ///
    order(has_doc has_title) ///
    note("Clustered standard errors at parish level in parentheses. " ///
         "All regressions include district fixed effects. " ///
         "* p<0.10, ** p<0.05, *** p<0.01") ///
    stats(N r2, fmt(0 3) ///
          labels("Observations" "R-squared")) ///
    replace
	

* ── 8. CONFLICT ANALYSIS ────────────────────────────
* Determinants of land disputes
logit conflict_ever ///
    has_doc head_female head_age head_literate ///
    i.district, ///
    cluster(parish_ec) or

eststo conflict_model
esttab conflict_model using "$output/table3_conflict.csv", ///
    eform se star(* 0.10 ** 0.05 *** 0.01) ///
    label title("Table 3: Determinants of Land Disputes (Odds Ratios)") ///
    replace

* After the logit command:
margins, dydx(has_doc head_female)

*Average marginal effects from the logistic regression indicate that possession of land documentation is *associated with a 2.7 percentage point increase in the probability of having experienced land conflict. *Female-headed households are also significantly more likely to report conflict, with a 14.2 percentage point *higher probability. These results reinforce the view that documentation is not necessarily protective and may *instead be linked to underlying dispute dynamics.	
	
	
* ── 10. SAVE FINAL DATASET ──────────────────────────
save "$data/analytical_dataset_baseline.dta", replace


	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
log close