# Extracted from test-pb52-calibration.R:52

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
r <- pb52_ranking
p <- attr(r, "protocol")
expect_identical(p$estimator$method, "legacy")
expect_identical(p$estimator$bracket_bw, "scott.pooled")
expect_equal(nrow(r), 45L)
expect_equal(sum(r$at_ceiling), 23L)
expect_equal(p$k, 22L)
expect_equal(sum(!is.na(r$pr_jsd)), 22L)
expect_equal(sum(r$flag %in% TRUE), 0L)
expect_identical(r$group[r$set_aside %in% TRUE], "3' | u")
expect_equal(abs(r$bw_shift[r$group == "3' | u"]), 6 / 22)
expect_true(all(r$rank_licensed))
expect_true(all(r$flag_licensed))
