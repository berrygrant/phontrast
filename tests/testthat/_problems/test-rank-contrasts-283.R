# Extracted from test-rank-contrasts.R:283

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
d <- cohort_fixture(n = 60, plant = FALSE, ceiling = FALSE)
est <- modifyList(recommended_estimator(2), list(bw = "scott.diag", engine = "fast_diag"))
r <- suppressWarnings(rank_contrasts(d, c("f1", "f2"), "vowel", "speaker",
                                       estimator = est, bw_check = FALSE))
s02 <- d[d$speaker == "s02", ]
expect_equal(
    r$sqrt_jsd[r$group == "s02"],
    sqrt(jsd_kde_nd(s02, c("f1", "f2"), "vowel", method = "legacy",
                    bw = "scott.diag", engine = "fast_diag"))
  )
expect_equal(attr(r, "protocol")$estimator$engine, "fast_diag")
est_mc <- modifyList(recommended_estimator(2), list(method = "mc", loo = TRUE))
r_mc <- suppressWarnings(rank_contrasts(d, c("f1", "f2"), "vowel", "speaker",
                                          estimator = est_mc, bw_check = FALSE))
expect_equal(r_mc$sqrt_jsd[r_mc$group == "s02"],
               sqrt(jsd_kde_nd(s02, c("f1", "f2"), "vowel", method = "mc", loo = TRUE)))
expect_equal(r_mc$shared_mass[r_mc$group == "s02"],
               percent_overlap_kde(s02, c("f1", "f2"), "vowel", method = "mc"))
est_old <- list(bw = "Hpi", engine = "ks", eval_n = NULL, loo = TRUE)
r_old <- suppressWarnings(rank_contrasts(d, c("f1", "f2"), "vowel", "speaker",
                                           estimator = est_old, bw_check = FALSE))
expect_identical(attr(r_old, "protocol")$estimator$method, "legacy")
expect_identical(attr(r_old, "protocol")$estimator$eval_on, "pooled")
expect_identical(attr(r_old, "protocol")$estimator$bracket_bw, "scott.pooled")
