# Test fixtures

## Peterson and Barney (1952): the tokens

- `pb52_f1f2.csv`: `vowel,f1,f2`, 1,520 tokens (ten vowels, 152 tokens each;
  X-SAMPA labels `3'`, `A`, `E`, `I`, `O`, `U`, `V`, `i`, `u`, `{`). The
  de-identified slice the lab's replication code reads (no speaker, sex, or
  repetition columns). Copied byte for byte from
  `projects/p-phontrast-methods/analysis/matched_bc/output/pb52_f1f2_deident.csv`
  in `berrygrant/lab-agents` (sha256 `bea041eb...18628ab`; the same file at
  commit `91182f09`).

The F1/F2 values are published measurements (Peterson, G. E., & Barney, H. L.
(1952). Control methods used in a study of the vowels. *JASA*, 24(2), 175--184,
<https://doi.org/10.1121/1.1906875>) and circulate as a standard public data
set, for example as `phonTools::pb52`.

## The mc regression of `rank_contrasts()` (2.6.0)

`test-pb52-mc.R` checks that `rank_contrasts()`, on its default Monte-Carlo
estimator, reproduces the lab's mc rerun of the 45 pairs and applies the 2.6.0
thresholds.

- `pb52_mc_per_pair.csv`: one row per pair, `label_a`, `label_b`, `n_a`, `n_b`,
  `pillai`, `sqrt_jsd` (`method = "mc"`, per-vowel plug-in bandwidth, partial
  leave-one-out), and `jasa_legacy_sqrt_jsd` (the JASA-era legacy value, for
  comparison). A column subset of
  `projects/p-phontrast-methods/analysis/labphon_pb52/output/pb52_pairs.csv` in
  `berrygrant/lab-agents` at commit `91182f09` (sha256 `ac83b565...7870f5`), with
  the IPA and the other measures' columns dropped so the file is ASCII; the
  values are unchanged. Pairs are named in Peterson and Barney's vowel order.
  The Spearman correlations the test checks are rows of `pb52_summary.csv` in
  the same directory (sha256 `16da738c...211ce4`).

## The legacy regression: reproducing phontrast 2.5.1

`test-pb52-legacy.R` checks that the explicit legacy path,
`estimator = recommended_estimator(2, method = "legacy")`, reproduces the
2.5.1 outcome: the ranking-protocol values of the JASA-era manuscript
(JASA-14548R1, Sec. VII A; rejected 2026-11-28, its calibration superseded).

- `pb52_paper_per_pair.csv`: the JASA-era per-pair values, one row per pair:
  step 1 (`step1_sqrt_jsd`, `step1_pillai`, `step1_kde_overlap`; plug-in
  bandwidth), the ceiling (`step5_saturated`, sqrt(JSD) >= 0.99), the
  percentile ranks and flag over the 22 pairs below the ceiling (`*_Bprime`),
  and the bandwidth check (`step4_sqrt_jsd_x0p5`, `step4_sqrt_jsd_x2`,
  `step4_rank_shift_Bprime`, `step4_set_aside_Bprime`). A column subset of
  `projects/p-phontrast-methods/analysis/sim/output/procedure/procedure_per_pair_PB52.csv`
  in `berrygrant/lab-agents` (sha256 `5da96729...6457d11`), with the IPA
  display columns dropped so the file is ASCII.
