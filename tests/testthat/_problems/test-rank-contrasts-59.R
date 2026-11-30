# Extracted from test-rank-contrasts.R:59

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
f2 <- protocol_floors(2)
expect_equal(f2$rank_floor, 50)
expect_equal(f2$flag_floor, 100)
expect_false(f2$ordering_only)
expect_equal(protocol_floors(1)$rank_floor, 50)
f4 <- protocol_floors(4)
expect_equal(f4$rank_floor, 200)
expect_equal(f4$flag_floor, 200)
expect_equal(protocol_floors(3), modifyList(f4, list(d = 3L)))
f8 <- protocol_floors(8)
expect_equal(f8$rank_floor, 500)
expect_identical(f8$flag_floor, Inf)
expect_equal(protocol_floors(5)$rank_floor, 500)
f13 <- protocol_floors(13)
expect_identical(f13$rank_floor, Inf)
expect_true(f13$ordering_only)
