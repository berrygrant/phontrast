# Extracted from test-rank-contrasts.R:245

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
ok <- !r$at_ceiling
expect_true(all(is.finite(r$sqrt_jsd_half[ok])))
expect_true(all(is.finite(r$sqrt_jsd_double[ok])))
expect_true(all(r$sqrt_jsd_half[ok] != r$sqrt_jsd_double[ok]))
s05 <- d[d$speaker == "s05", ]
pooled_sqrt_jsd <- function(df, s) {
    X <- as.matrix(df[, c("f1", "f2")])
    h <- s * nrow(X)^(-1 / 6) * apply(X, 2, stats::sd)
    dens <- function(train) {
      apply(X, 1, function(x) {
        mean(stats::dnorm(x[1], train[, 1], h[1]) * stats::dnorm(x[2], train[, 2], h[2]))
      })
    }
    sqrt(jsd(dens(X[df$vowel == "ih", ]), dens(X[df$vowel == "eh", ])))
  }
expect_equal(r$sqrt_jsd_half[r$group == "s05"], pooled_sqrt_jsd(s05, 0.5))
expect_equal(r$sqrt_jsd_double[r$group == "s05"], pooled_sqrt_jsd(s05, 2))
r_cat <- rank_contrasts(
    d, c("f1", "f2"), "vowel", "speaker",
    estimator = modifyList(recommended_estimator(2), list(bracket_bw = "scott.diag"))
  )
expect_equal(
    r_cat$sqrt_jsd_half[r_cat$group == "s05"],
    sqrt(jsd_kde_nd(s05, c("f1", "f2"), "vowel", method = "legacy",
                    bw = "scott.diag", bw_scale = 0.5))
  )
expect_equal(r_cat$sqrt_jsd, r$sqrt_jsd)
expect_true(is.logical(r$set_aside))
expect_true(is.logical(r$sign_change))
expect_true(all(abs(r$bw_shift[ok]) <= 1))
expect_true(is.na(r$bw_shift[!ok]))
expect_false(any(r$set_aside[grepl("^s", r$group)]))
