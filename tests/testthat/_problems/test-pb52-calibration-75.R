# Extracted from test-pb52-calibration.R:75

# setup ------------------------------------------------------------------------
library(testthat)
test_env <- simulate_test_env(package = "phontrast", path = "..")
attach(test_env, warn.conflicts = FALSE)

# prequel ----------------------------------------------------------------------
pb52_tokens <- utils::read.csv(
  test_path("fixtures", "pb52_f1f2.csv"),
  stringsAsFactors = FALSE, encoding = "UTF-8"
)
pb52_paper <- utils::read.csv(
  test_path("fixtures", "pb52_paper_per_pair.csv"),
  stringsAsFactors = FALSE, encoding = "UTF-8"
)
pb52_paper$group <- paste(pb52_paper$label_a, pb52_paper$label_b, sep = " | ")
pb52_stacked <- do.call(rbind, lapply(seq_len(nrow(pb52_paper)), function(i) {
  d <- pb52_tokens[pb52_tokens$vowel %in% c(pb52_paper$label_a[i], pb52_paper$label_b[i]), ]
  d$pair <- pb52_paper$group[i]
  d
}))
pb52_ranking <- rank_contrasts(pb52_stacked, c("f1", "f2"), "vowel", "pair")
pb52_merged <- merge(as.data.frame(pb52_ranking), pb52_paper, by = "group")

# test -------------------------------------------------------------------------
m <- pb52_merged
lg <- function(x) as.character(x) %in% c("TRUE", "True")
expect_equal(m$sqrt_jsd, m$step1_sqrt_jsd, tolerance = 1e-10)
expect_equal(m$shared_mass, m$step1_kde_overlap, tolerance = 1e-10)
expect_equal(m$pillai, m$step1_pillai, tolerance = 1e-10)
expect_equal(round(m$sqrt_jsd[m$group == "A | O"], 3), 0.627)
expect_identical(m$at_ceiling, lg(m$step5_saturated))
b <- !m$at_ceiling
expect_equal(m$pr_jsd[b], m$step2_pct_sqrt_jsd_Bprime[b], tolerance = 1e-12)
expect_equal(m$pr_pillai[b], m$step2_pct_pillai_Bprime[b], tolerance = 1e-12)
expect_identical(m$flag[b], lg(m$step2_flag_Bprime[b]))
expect_equal(m$sqrt_jsd_half, m$step4_sqrt_jsd_x0p5, tolerance = 1e-10)
expect_equal(m$sqrt_jsd_double, m$step4_sqrt_jsd_x2, tolerance = 1e-10)
expect_equal(abs(m$bw_shift[b]), m$step4_rank_shift_Bprime[b], tolerance = 1e-12)
expect_identical(m$set_aside[b], lg(m$step4_set_aside_Bprime[b]))
