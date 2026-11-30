# Extracted from test-rank-contrasts.R:88

# setup ------------------------------------------------------------------------
library(testthat)
test_env <- simulate_test_env(package = "phontrast", path = "..")
attach(test_env, warn.conflicts = FALSE)

# prequel ----------------------------------------------------------------------
cohort_fixture <- function(n = 100, seed = 11, gaps = seq(25, 200, length.out = 8),
                           plant = TRUE, ceiling = TRUE) {
  set.seed(seed)
  make <- function(id, gap, sd1 = 55, sd2 = 120) {
    data.frame(
      speaker = id,
      vowel = rep(c("ih", "eh"), each = n),
      f1 = c(rnorm(n, 500, sd1), rnorm(n, 500 + gap, sd1)),
      f2 = c(rnorm(n, 1900, sd2), rnorm(n, 1900 - gap, sd2)),
      stringsAsFactors = FALSE
    )
  }
  out <- do.call(rbind, Map(make, sprintf("s%02d", seq_along(gaps)), gaps))
  if (plant) {
    side <- sample(c(-1, 1), n, replace = TRUE)
    out <- rbind(out, data.frame(
      speaker = "plant",
      vowel = rep(c("ih", "eh"), each = n),
      f1 = c(rnorm(n, 500, 30), 500 + 95 * side + rnorm(n, 0, 30)),
      f2 = c(rnorm(n, 1900, 70), 1900 - 220 * side + rnorm(n, 0, 70)),
      stringsAsFactors = FALSE
    ))
  }
  if (ceiling) {
    out <- rbind(out, make("ceil", 900, sd1 = 40, sd2 = 90))
  }
  out
}
cohort_main <- cohort_fixture()
ranking_main <- rank_contrasts(cohort_main, c("f1", "f2"), "vowel", "speaker")

# test -------------------------------------------------------------------------
d <- cohort_main
r <- ranking_main
expect_s3_class(r, "phontrast_ranking")
expect_s3_class(r, "tbl_df")
expect_equal(nrow(r), 10L)
expect_named(r, c(
    "group", "n_tokens", "n_min", "sqrt_jsd", "pillai", "shared_mass",
    "at_ceiling", "pr_jsd", "pr_pillai", "rank_diff", "flag", "rank_licensed",
    "flag_licensed", "rank_basis", "sqrt_jsd_half", "sqrt_jsd_double",
    "bw_shift", "sign_change", "set_aside"
  ))
expect_equal(r$sqrt_jsd, sort(r$sqrt_jsd, decreasing = TRUE))
expect_true(all(r$n_min == 100L))
expect_true(all(r$n_tokens == 200L))
expect_true(all(r$sqrt_jsd >= 0 & r$sqrt_jsd <= 1))
expect_true(all(r$shared_mass >= 0 & r$shared_mass <= 1))
expect_true(all(r$pillai >= 0 & r$pillai <= 1))
p <- attr(r, "protocol")
expect_equal(p$d, 2L)
expect_equal(p$margin, 0.25)
expect_equal(p$estimator$bw, "Hpi")
expect_equal(p$estimator$method, "legacy")
