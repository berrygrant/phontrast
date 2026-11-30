# Extracted from test-protocol-helpers.R:77

# setup ------------------------------------------------------------------------
library(testthat)
test_env <- simulate_test_env(package = "phontrast", path = "..")
attach(test_env, warn.conflicts = FALSE)

# prequel ----------------------------------------------------------------------
protocol_fixture <- function(n = 60, seed = 2026) {
  set.seed(seed)
  data.frame(
    speaker = rep(c("s01", "s02"), each = 2 * n),
    vowel = rep(rep(c("ih", "eh"), each = n), 2),
    f1 = c(rnorm(n, 500, 55), rnorm(n, 600, 60),
           rnorm(n, 510, 60), rnorm(n, 640, 65)),
    f2 = c(rnorm(n, 1980, 150), rnorm(n, 1800, 155),
           rnorm(n, 1960, 160), rnorm(n, 1760, 165)),
    stringsAsFactors = FALSE
  )
}

# test -------------------------------------------------------------------------
for (d in c(1, 2, 4, 8, 13, 32)) {
    est <- recommended_estimator(d)
    expect_identical(est$method, "legacy")
    expect_identical(est$eval_on, "pooled")
    expect_false(est$loo)
    expect_identical(est$bracket_bw, "scott.pooled")
  }
low <- recommended_estimator(2)
expect_identical(low$bw, "Hpi")
expect_identical(low$engine, "ks")
expect_null(low$eval_n)
expect_identical(recommended_estimator(4)$tier, low$tier)
mid <- recommended_estimator(8)
expect_identical(mid$bw, "scott.diag")
expect_identical(mid$engine, "fast_diag")
expect_identical(mid$eval_n, 200L)
expect_identical(recommended_estimator(5)$tier, mid$tier)
expect_identical(recommended_estimator(13)$tier, mid$tier)
high <- recommended_estimator(32)
expect_identical(high$bw, "scott.diag")
expect_identical(high$engine, "fast_diag")
expect_identical(high$eval_n, 200L)
