# Regression test: rank_contrasts() on the mc estimator, on the 45
# Peterson--Barney F1 x F2 vowel pairs, reproduces the per-pair sqrt(JSD) and
# Pillai of the mc rerun in the lab repository (berrygrant/lab-agents @
# 91182f09, projects/p-phontrast-methods/analysis/labphon_pb52/output/
# pb52_pairs.csv and pb52_summary.csv), and applies the 2.6.0 thresholds: the
# 0.98 ceiling, the d = 2 rank floor of 50 tokens per category, no flag, and a
# bandwidth check that sets nothing aside. The fixtures and their provenance
# are described in fixtures/README.md. The 2.5.1 (legacy) outcome is tested in
# test-pb52-legacy.R.

pb52_tokens <- utils::read.csv(
  test_path("fixtures", "pb52_f1f2.csv"),
  stringsAsFactors = FALSE, encoding = "UTF-8"
)
pb52_mc <- utils::read.csv(
  test_path("fixtures", "pb52_mc_per_pair.csv"),
  stringsAsFactors = FALSE, encoding = "UTF-8"
)
pb52_mc$group <- paste(pb52_mc$label_a, pb52_mc$label_b, sep = " | ")

# One "speaker" per vowel pair, so each group is one measurement of one
# contrast.
pb52_mc_stacked <- do.call(rbind, lapply(seq_len(nrow(pb52_mc)), function(i) {
  d <- pb52_tokens[pb52_tokens$vowel %in% c(pb52_mc$label_a[i], pb52_mc$label_b[i]), ]
  d$pair <- pb52_mc$group[i]
  d
}))

pb52_mc_ranking <- quiet_rank(pb52_mc_stacked, c("f1", "f2"), "vowel", "pair")
pb52_mc_merged <- merge(as.data.frame(pb52_mc_ranking), pb52_mc, by = "group")

test_that("the mc fixture is the lab rerun's 45 pairs of 152 tokens", {
  expect_equal(nrow(pb52_mc), 45L)
  expect_true(all(pb52_mc$n_a == 152L & pb52_mc$n_b == 152L))
  expect_equal(nrow(pb52_mc_merged), 45L)
})

test_that("rank_contrasts() on mc reproduces the lab rerun's per-pair values", {
  m <- pb52_mc_merged
  expect_identical(attr(pb52_mc_ranking, "protocol")$estimator$method, "mc")
  expect_equal(m$sqrt_jsd.x, m$sqrt_jsd.y, tolerance = 1e-10)
  expect_equal(m$pillai.x, m$pillai.y, tolerance = 1e-10)
  # and the lab's summary of those values (pb52_summary.csv): 20 pairs at
  # sqrt(JSD) >= 0.99 on mc against 23 on the JASA-era legacy values, and the
  # Spearman correlation with Pillai over all pairs and below 0.99
  expect_equal(sum(m$sqrt_jsd.y >= 0.99), 20L)
  expect_equal(sum(m$jasa_legacy_sqrt_jsd >= 0.99), 23L)
  expect_equal(stats::cor(m$sqrt_jsd.x, m$pillai.x, method = "spearman"),
               0.980379878040519, tolerance = 1e-12)
  below <- m$sqrt_jsd.x < 0.99
  expect_equal(sum(below), 25L)
  expect_equal(stats::cor(m$sqrt_jsd.x[below], m$pillai.x[below], method = "spearman"),
               0.963846153846154, tolerance = 1e-12)
})

test_that("rank_contrasts() on mc applies the 2.6.0 thresholds to PB52", {
  r <- pb52_mc_ranking
  p <- attr(r, "protocol")
  expect_equal(nrow(r), 45L)
  # the 0.98 ceiling sets 25 pairs apart and ranks the other 20
  expect_equal(p$ceiling, 0.98)
  expect_equal(sum(r$at_ceiling), 25L)
  expect_equal(p$k, 20L)
  expect_equal(sum(!is.na(r$pr_jsd)), 20L)
  # 152 tokens per vowel clears the d = 2 rank floor of 50
  expect_true(all(r$rank_licensed))
  expect_true(all(r$rank_basis == "sqrt_jsd"))
  # no flag and no set-aside without an mc calibration
  expect_true(all(is.na(r$flag)))
  expect_false(any(r$flag_licensed))
  expect_true(all(is.na(r$set_aside)))
  expect_true(all(is.finite(r$bw_shift[!r$at_ceiling])))
})
