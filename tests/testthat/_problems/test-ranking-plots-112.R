# Extracted from test-ranking-plots.R:112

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
skip_if_not_installed("ggplot2")
p <- inspect_contrast(ranking_plot, "plant")
expect_s3_class(p, "ggplot")
built <- ggplot2::ggplot_build(p)
expect_equal(nrow(built$layout$layout), 3L)
m <- attr(p, "inspect_metrics")
expect_equal(m$bw_scale, c(0.5, 1, 2))
expect_true(all(is.finite(m$sqrt_jsd)))
expect_true(all(is.finite(m$shared_mass)))
row <- ranking_plot[ranking_plot$group == "plant", ]
expect_equal(m$sqrt_jsd[m$bw_scale == 0.5], row$sqrt_jsd_half)
expect_equal(m$sqrt_jsd[m$bw_scale == 2], row$sqrt_jsd_double)
expect_true(all(m$pillai == row$pillai))
expect_identical(p$labels$title, "plant")
expect_match(p$labels$subtitle, "flagged")
expect_match(p$labels$subtitle, "bandwidth check")
expect_match(p$labels$caption, "pooled scott.diag x0.5/1/2")
