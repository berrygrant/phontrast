# Extracted from test-ranking-plots.R:75

# setup ------------------------------------------------------------------------
library(testthat)
test_env <- simulate_test_env(package = "phontrast", path = "..")
attach(test_env, warn.conflicts = FALSE)

# prequel ----------------------------------------------------------------------
.ranking_plot_cohort <- function(n = 100, seed = 5) {
  set.seed(seed)
  gaps <- seq(25, 200, length.out = 8)
  make <- function(id, gap) data.frame(
    speaker = id,
    vowel = rep(c("ih", "eh"), each = n),
    f1 = c(rnorm(n, 500, 55), rnorm(n, 500 + gap, 55)),
    f2 = c(rnorm(n, 1900, 120), rnorm(n, 1900 - gap, 120)),
    stringsAsFactors = FALSE
  )
  out <- do.call(rbind, Map(make, sprintf("s%02d", seq_along(gaps)), gaps))
  side <- sample(c(-1, 1), n, replace = TRUE)
  rbind(out, data.frame(
    speaker = "plant",
    vowel = rep(c("ih", "eh"), each = n),
    f1 = c(rnorm(n, 500, 30), 500 + 95 * side + rnorm(n, 0, 30)),
    f2 = c(rnorm(n, 1900, 70), 1900 - 220 * side + rnorm(n, 0, 70)),
    stringsAsFactors = FALSE
  ))
}
.ranking_layer_geoms <- function(p) {
  vapply(p$layers, function(l) class(l$geom)[1], character(1))
}
cohort_plot <- .ranking_plot_cohort()
ranking_plot <- rank_contrasts(cohort_plot, c("f1", "f2"), "vowel", "speaker")

# test -------------------------------------------------------------------------
df <- as.data.frame(ranking_plot)
status <- phontrast:::.ranking_status(df)
expect_s3_class(status, "factor")
expect_true(df$flag[df$group == "plant"])
expect_true(df$set_aside[df$group == "plant"])
expect_identical(as.character(status[df$group == "plant"]), "set aside")
df_kept <- df
df_kept$set_aside[df_kept$group == "plant"] <- FALSE
expect_identical(
    as.character(phontrast:::.ranking_status(df_kept)[df_kept$group == "plant"]),
    "flagged"
  )
expect_true(all(as.character(status[grepl("^s", df$group)]) == "agrees"))
