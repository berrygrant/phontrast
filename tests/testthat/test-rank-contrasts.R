# Tests for rank_contrasts() and protocol_floors(): deprecated in 2.6.0, run on
# the mc estimator with the thresholds the two-dimensional mc evidence
# supports, and still able to reproduce a 2.5.1 (legacy) ranking. quiet_rank()
# and legacy_rank() are in helper-ranking.R.

# A cohort of eight speakers with a graded F1/F2 mean gap, one planted
# disagreement (equal means, so Pillai ~ 0, but a bimodal second category, so
# sqrt(JSD) is substantial), and one speaker at the ceiling.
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

# The default-settings ranking of the full cohort (mc), and its 2.5.1
# counterpart (legacy), computed once and shared.
cohort_main <- cohort_fixture()
ranking_main <- quiet_rank(cohort_main, c("f1", "f2"), "vowel", "speaker")
ranking_legacy <- legacy_rank(cohort_main, c("f1", "f2"), "vowel", "speaker")

# Legacy rankings of the small cohorts below warn that fewer than eight speakers
# are ranked, as 2.5.1 did; tests not about that warning silence it.
legacy_rank_small <- function(...) suppressWarnings(legacy_rank(...))

# ---- deprecation and the mc message --------------------------------------------

test_that("rank_contrasts() and protocol_floors() are deprecated", {
  d <- cohort_fixture(n = 60, plant = FALSE, ceiling = FALSE)
  expect_warning(
    suppressMessages(rank_contrasts(d, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE)),
    "deprecated",
    class = "deprecatedWarning"
  )
  expect_warning(protocol_floors(2), "deprecated", class = "deprecatedWarning")
})

test_that("on mc, rank_contrasts() says what it does not decide", {
  d <- cohort_fixture(n = 60, plant = FALSE, ceiling = FALSE)
  run <- function(...) {
    suppressWarnings(
      capture_messages(rank_contrasts(...)),
      classes = "deprecatedWarning"
    )
  }
  msg <- run(d, c("f1", "f2"), "vowel", "speaker")
  expect_match(msg, "no speaker is flagged", all = FALSE)
  expect_match(msg, "sets no speaker aside", all = FALSE)
  expect_match(msg, "not calibrated on mc", all = FALSE)
  expect_false(any(grepl("No sqrt\\(JSD\\) rank is licensed", msg)))
  msg_off <- run(d, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE, margin = 0.3)
  expect_false(any(grepl("aside", msg_off)))
  expect_match(msg_off, "supplied `margin` is not applied", all = FALSE)
  msg_1d <- run(d, "f1", "vowel", "speaker", bw_check = FALSE)
  expect_match(msg_1d, "No sqrt\\(JSD\\) rank is licensed at d = 1", all = FALSE)
  # the legacy path is silent about calibration, as in 2.5.1
  msg_legacy <- suppressWarnings(run(d, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE,
                                     estimator = recommended_estimator(2, method = "legacy")))
  expect_length(msg_legacy, 0L)
})

# ---- protocol_floors() -------------------------------------------------------

test_that("protocol_floors() gives the mc floors: d = 2 only, no flag", {
  f2 <- quiet_floors(2)
  expect_identical(f2$method, "mc")
  expect_equal(f2$rank_floor, 50)
  expect_identical(f2$flag_floor, Inf)
  expect_true(f2$calibrated)
  expect_identical(f2$calibrated_at, 2L)
  for (d in c(1, 3, 4, 8, 13)) {
    f <- quiet_floors(d)
    expect_identical(f$rank_floor, Inf)
    expect_identical(f$flag_floor, Inf)
    expect_false(f$calibrated)
  }
  expect_error(quiet_floors(0), "positive integer")
  expect_error(quiet_floors(c(2, 4)), "positive integer")
  expect_error(quiet_floors(2, method = "kde"), "should be one of")
})

test_that("protocol_floors(method = 'legacy') gives the 2.5.1 floors", {
  f2 <- quiet_floors(2, method = "legacy")
  expect_equal(f2$rank_floor, 50)
  expect_equal(f2$flag_floor, 100)
  expect_false(f2$ordering_only)
  expect_equal(quiet_floors(1, method = "legacy")$rank_floor, 50)
  f4 <- quiet_floors(4, method = "legacy")
  expect_equal(f4$rank_floor, 200)
  expect_equal(f4$flag_floor, 200)
  # untabulated dimensionalities take the next higher calibrated floors
  expect_equal(quiet_floors(3, method = "legacy"), modifyList(f4, list(d = 3L)))
  f8 <- quiet_floors(8, method = "legacy")
  expect_equal(f8$rank_floor, 500)
  expect_identical(f8$flag_floor, Inf)
  expect_equal(quiet_floors(5, method = "legacy")$rank_floor, 500)
  f13 <- quiet_floors(13, method = "legacy")
  expect_identical(f13$rank_floor, Inf)
  expect_true(f13$ordering_only)
})

# ---- rank_contrasts(): structure, measures, ranks ----------------------------

test_that("rank_contrasts() returns the ranking table, sorted by sqrt(JSD)", {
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
  expect_identical(p$margin, NA_real_)
  expect_equal(p$ceiling, 0.98)
  expect_equal(p$estimator$bw, "Hpi")
  expect_equal(p$estimator$method, "mc")
  expect_true(p$estimator$loo)
  expect_equal(p$estimator$bracket_bw, "same")
  # every threshold applied carries the evidence it comes from
  expect_true(p$calibration$calibrated)
  expect_match(p$calibration$evidence[["source"]], "91182f09")
  expect_match(p$calibration$evidence[["rank_floor"]], "summary_d2.csv")
  expect_match(p$calibration$evidence[["ceiling"]], "resolving_power_d2.csv")
  expect_match(p$calibration$evidence[["flag"]], "none")
})

test_that("the reported measures are the package's mc estimators on the same tokens", {
  d <- cohort_fixture(n = 60, plant = FALSE, ceiling = FALSE)
  r <- quiet_rank(d, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE)
  s03 <- d[d$speaker == "s03", ]
  expect_equal(r$sqrt_jsd[r$group == "s03"],
               sqrt(jsd_kde_nd(s03, c("f1", "f2"), "vowel", method = "mc",
                               bw = "Hpi", loo = TRUE)))
  # and so phontrast() reports the same sqrt(JSD) for the same tokens
  m <- phontrast(s03, c("f1", "f2"), "vowel", metrics = "js_distance", progress = FALSE)
  expect_equal(r$sqrt_jsd[r$group == "s03"], m$js_distance)
  expect_equal(r$shared_mass[r$group == "s03"],
               percent_overlap_kde(s03, c("f1", "f2"), "vowel", method = "mc"))
  expect_equal(r$pillai[r$group == "s03"],
               pillai_overlap(s03, c("f1", "f2"), "vowel")$pillai)
  # the legacy path reads the legacy estimators, as 2.5.1 did
  rl <- legacy_rank_small(d, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE)
  expect_equal(rl$sqrt_jsd[rl$group == "s03"],
               sqrt(jsd_kde_nd(s03, c("f1", "f2"), "vowel", method = "legacy")))
  expect_equal(rl$shared_mass[rl$group == "s03"],
               percent_overlap_kde(s03, c("f1", "f2"), "vowel", method = "legacy"))
  expect_equal(rl$pillai, r$pillai[match(rl$group, r$group)])
})

test_that("speakers are ranked on the percentile scale and a graded ordering is recovered", {
  r <- ranking_main
  ranked <- r[!r$at_ceiling, ]
  k <- nrow(ranked)
  expect_equal(sort(ranked$pr_jsd), (seq_len(k) - 0.5) / k)
  expect_equal(sort(ranked$pr_pillai), (seq_len(k) - 0.5) / k)
  expect_equal(ranked$rank_diff, ranked$pr_jsd - ranked$pr_pillai)
  graded <- ranked[grepl("^s", ranked$group), ]
  gap <- as.integer(sub("s", "", graded$group))
  expect_gt(stats::cor(graded$sqrt_jsd, gap, method = "spearman"), 0.9)
  expect_gt(stats::cor(graded$pillai, gap, method = "spearman"), 0.9)
})

test_that("the ceiling speaker is set apart but keeps Pillai and shared mass", {
  d <- cohort_main
  r <- ranking_main
  ceil <- r[r$group == "ceil", ]
  expect_true(ceil$at_ceiling)
  expect_gte(ceil$sqrt_jsd, 0.98)
  expect_true(is.na(ceil$pr_jsd))
  expect_true(is.na(ceil$pr_pillai))
  expect_true(is.na(ceil$flag))
  expect_false(is.na(ceil$pillai))
  expect_false(is.na(ceil$shared_mass))
  # on mc s07 (sqrt(JSD) 0.986) is beyond the 0.98 ceiling too
  expect_true(r$at_ceiling[r$group == "s07"])
  expect_equal(attr(r, "protocol")$k, 8L)
  expect_equal(attr(r, "protocol")$n_ceiling, 2L)
  expect_equal(attr(ranking_legacy, "protocol")$n_ceiling, 1L)
  # the mc ceiling is 0.98, the legacy one 0.99
  expect_true(all(r$at_ceiling == (r$sqrt_jsd >= 0.98)))
  expect_equal(attr(ranking_legacy, "protocol")$ceiling, 0.99)
  expect_true(all(ranking_legacy$at_ceiling == (ranking_legacy$sqrt_jsd >= 0.99)))
  # an explicit ceiling is honoured; a stricter one pulls more speakers out
  r2 <- quiet_rank(d, c("f1", "f2"), "vowel", "speaker", ceiling = 0.5, bw_check = FALSE)
  expect_gt(sum(r2$at_ceiling), 1L)
  expect_equal(sum(!is.na(r2$pr_jsd)), sum(!r2$at_ceiling))
})

# ---- the flag ----------------------------------------------------------------

test_that("on mc no speaker is flagged; rank_diff is still reported", {
  r <- ranking_main
  plant <- r[r$group == "plant", ]
  expect_lt(plant$pillai, 0.1)
  expect_gt(plant$sqrt_jsd, 0.4)
  # the disagreement is there to read...
  expect_gte(plant$rank_diff, 0.25)
  # ...but no margin is calibrated on mc, so nothing is flagged
  expect_true(all(is.na(r$flag)))
  expect_false(any(r$flag_licensed))
  expect_true(plant$rank_licensed)
  expect_identical(plant$rank_basis, "sqrt_jsd")
  # a supplied margin does not bring the flag back
  r_m <- quiet_rank(cohort_main, c("f1", "f2"), "vowel", "speaker",
                    margin = 0.1, bw_check = FALSE)
  expect_true(all(is.na(r_m$flag)))
})

test_that("on legacy the planted disagreement is flagged, as in 2.5.1", {
  r <- ranking_legacy
  plant <- r[r$group == "plant", ]
  expect_gte(plant$rank_diff, 0.25)
  expect_true(plant$flag)
  expect_true(plant$flag_licensed)
  expect_equal(attr(r, "protocol")$margin, 0.25)
  # the Gaussian speakers agree
  expect_false(any(r$flag[grepl("^s", r$group)]))
  # the margin is a dial
  r_loose <- legacy_rank(cohort_main, c("f1", "f2"), "vowel", "speaker",
                         margin = 0.9, bw_check = FALSE)
  expect_false(any(r_loose$flag, na.rm = TRUE))
})

# ---- licensing ---------------------------------------------------------------

test_that("the mc rank floor is 50 tokens per category at d = 2, read per speaker", {
  d <- cohort_fixture(n = 30, plant = FALSE, ceiling = FALSE)
  r <- quiet_rank(d, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE)
  expect_true(all(!r$rank_licensed))
  expect_true(all(r$rank_basis == "pillai"))
  expect_true(all(is.na(r$flag)))
  expect_false(any(is.na(r$rank_diff[!r$at_ceiling])))

  d60 <- cohort_fixture(n = 60, plant = FALSE, ceiling = FALSE)
  r60 <- quiet_rank(d60, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE)
  expect_true(all(r60$rank_licensed))
  expect_true(all(r60$rank_basis == "sqrt_jsd"))

  # unequal counts: the smaller category governs
  d_uneq <- d60
  drop <- which(d_uneq$speaker == "s01" & d_uneq$vowel == "eh")[1:20]
  d_uneq <- d_uneq[-drop, ]
  r_uneq <- quiet_rank(d_uneq, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE)
  expect_equal(r_uneq$n_min[r_uneq$group == "s01"], 40L)
  expect_false(r_uneq$rank_licensed[r_uneq$group == "s01"])
  expect_true(all(r_uneq$rank_licensed[r_uneq$group != "s01"]))
})

test_that("on mc no sqrt(JSD) rank is licensed at any d but 2", {
  d <- cohort_fixture(n = 100, plant = FALSE, ceiling = FALSE)
  d$f3 <- d$f1 * 0.3 + rnorm(nrow(d), 0, 40)
  r3 <- quiet_rank(d, c("f1", "f2", "f3"), "vowel", "speaker", bw_check = FALSE)
  expect_identical(attr(r3, "protocol")$floors$rank_floor, Inf)
  expect_false(attr(r3, "protocol")$floors$calibrated)
  expect_true(all(!r3$rank_licensed))
  expect_true(all(r3$rank_basis == "pillai"))
  expect_true(all(is.na(r3$flag)))
  # d = 1 too: the evidence is two-dimensional
  r1 <- quiet_rank(d, "f1", "vowel", "speaker", bw_check = FALSE)
  expect_true(all(!r1$rank_licensed))
  expect_true(all(r1$rank_basis == "pillai"))
})

test_that("on legacy the 2.5.1 floors apply, and the d >= 2n rule", {
  d <- cohort_fixture(n = 60, plant = FALSE, ceiling = FALSE)
  r <- legacy_rank_small(d, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE)
  expect_true(all(r$rank_licensed))
  expect_true(all(!r$flag_licensed))
  d30 <- cohort_fixture(n = 30, plant = FALSE, ceiling = FALSE)
  d30$f3 <- d30$f1 * 0.3 + rnorm(nrow(d30), 0, 40)
  r3 <- legacy_rank_small(d30, c("f1", "f2", "f3"), "vowel", "speaker", bw_check = FALSE)
  expect_equal(attr(r3, "protocol")$floors$rank_floor, 200)
  expect_true(all(!r3$rank_licensed))
  expect_true(all(is.na(r3$flag)))
  # the flag is undefined when d >= 2 * n_min even if the floors were met
  expect_false(phontrast:::.flag_defined(d = 4L, n_min = 2L))
  expect_true(phontrast:::.flag_defined(d = 2L, n_min = 100L))
})

# ---- bandwidth check -----------------------------------------------------------

test_that("on mc the bandwidth check brackets each category's own bandwidth and sets nothing aside", {
  d <- cohort_main
  r <- ranking_main
  ok <- !r$at_ceiling
  s05 <- d[d$speaker == "s05", ]
  for (s in c(0.5, 2)) {
    col <- if (s == 0.5) "sqrt_jsd_half" else "sqrt_jsd_double"
    expect_equal(
      r[[col]][r$group == "s05"],
      sqrt(jsd_kde_nd(s05, c("f1", "f2"), "vowel", method = "mc", bw = "Hpi",
                      loo = TRUE, bw_scale = s))
    )
  }
  expect_true(all(is.finite(r$sqrt_jsd_half[ok])))
  expect_true(all(is.finite(r$sqrt_jsd_double[ok])))
  expect_true(all(abs(r$bw_shift[ok]) <= 1))
  expect_true(all(is.na(r$bw_shift[!ok])))
  expect_true(is.logical(r$set_aside) && all(is.na(r$set_aside)))
  expect_true(is.logical(r$sign_change) && all(is.na(r$sign_change)))

  r_off <- quiet_rank(d, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE)
  expect_false(any(c("sqrt_jsd_half", "sqrt_jsd_double", "bw_shift",
                     "sign_change", "set_aside") %in% names(r_off)))
})

test_that("on legacy the bandwidth check is that of 2.5.1", {
  d <- cohort_main
  r <- ranking_legacy
  ok <- !r$at_ceiling
  expect_true(all(r$sqrt_jsd_half[ok] != r$sqrt_jsd_double[ok]))
  # one diagonal Scott bandwidth from the pooled pair, halved and doubled, for
  # both categories, read off the legacy estimator (recomputed here by hand
  # from the product Gaussian kernel)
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
  # bracket_bw = "scott.diag" selects the Scott bandwidth per category instead
  r_cat <- quiet_rank(
    d, c("f1", "f2"), "vowel", "speaker",
    estimator = modifyList(recommended_estimator(2, method = "legacy"),
                           list(bracket_bw = "scott.diag"))
  )
  expect_equal(
    r_cat$sqrt_jsd_half[r_cat$group == "s05"],
    sqrt(jsd_kde_nd(s05, c("f1", "f2"), "vowel", method = "legacy",
                    bw = "scott.diag", bw_scale = 0.5))
  )
  expect_equal(r_cat$sqrt_jsd, r$sqrt_jsd)
  expect_true(is.logical(r$set_aside) && !anyNA(r$set_aside[ok]))
  # a graded Gaussian cohort is stable under smoothing
  expect_false(any(r$set_aside[grepl("^s", r$group)]))
})

# ---- estimator settings, dropping, errors, print -------------------------------

test_that("estimator settings are validated and honoured", {
  d <- cohort_fixture(n = 60, plant = FALSE, ceiling = FALSE)
  s02 <- d[d$speaker == "s02", ]
  est <- modifyList(recommended_estimator(2), list(bw = "scott.diag", engine = "fast_diag"))
  r <- quiet_rank(d, c("f1", "f2"), "vowel", "speaker", estimator = est, bw_check = FALSE)
  expect_equal(
    r$sqrt_jsd[r$group == "s02"],
    sqrt(jsd_kde_nd(s02, c("f1", "f2"), "vowel", method = "mc",
                    bw = "scott.diag", engine = "fast_diag"))
  )
  expect_equal(attr(r, "protocol")$estimator$engine, "fast_diag")

  # a list without `method` takes "mc" and the bracket that goes with it
  est_bare <- list(bw = "Hpi", engine = "ks", eval_n = NULL, loo = TRUE)
  r_bare <- quiet_rank(d, c("f1", "f2"), "vowel", "speaker", estimator = est_bare,
                       bw_check = FALSE)
  expect_identical(attr(r_bare, "protocol")$estimator$method, "mc")
  expect_identical(attr(r_bare, "protocol")$estimator$eval_on, "pooled")
  expect_identical(attr(r_bare, "protocol")$estimator$bracket_bw, "same")
  r_def <- quiet_rank(d, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE)
  expect_equal(r_bare$sqrt_jsd, r_def$sqrt_jsd)
  # ... and a legacy list without `bracket_bw` takes the 2.5.1 pooled bracket
  r_leg <- suppressWarnings(quiet_rank(
    d, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE,
    estimator = list(method = "legacy", bw = "Hpi", engine = "ks", eval_n = NULL, loo = FALSE)
  ))
  expect_identical(attr(r_leg, "protocol")$estimator$bracket_bw, "scott.pooled")

  bad <- function(...) modifyList(recommended_estimator(2), list(...))
  run <- function(est) quiet_rank(d, c("f1", "f2"), "vowel", "speaker", estimator = est)
  expect_error(run(bad(method = "kde")), "estimator\\$method")
  expect_error(run(bad(eval_on = "grid")), "estimator\\$eval_on")
  expect_error(run(bad(eval_on = "pooled_sample")), "estimator\\$eval_n")
  expect_error(run(bad(bracket_bw = "Hpi")), "estimator\\$bracket_bw")
  expect_error(run("Hpi"), "estimator")
  expect_error(run(list(bw = "nope", engine = "ks", eval_n = NULL, loo = TRUE)),
               "estimator\\$bw")
})

test_that("speakers with too few tokens are left out with a message", {
  d <- cohort_fixture(n = 60, plant = FALSE, ceiling = FALSE)
  d <- rbind(d, data.frame(speaker = "tiny", vowel = rep(c("ih", "eh"), each = 4),
                           f1 = rnorm(8, 500, 50), f2 = rnorm(8, 1900, 100),
                           stringsAsFactors = FALSE))
  d <- rbind(d, data.frame(speaker = "onecat", vowel = "ih",
                           f1 = rnorm(30, 500, 50), f2 = rnorm(30, 1900, 100),
                           stringsAsFactors = FALSE))
  msgs <- suppressWarnings(
    capture_messages(r <- rank_contrasts(d, c("f1", "f2"), "vowel", "speaker",
                                         bw_check = FALSE)),
    classes = "deprecatedWarning"
  )
  expect_match(msgs, "not measured: onecat, tiny|not measured: tiny, onecat", all = FALSE)
  expect_false(any(c("tiny", "onecat") %in% r$group))
  expect_equal(attr(r, "protocol")$n_dropped, 2L)
})

test_that("small sets warn on legacy only, and nothing to rank is an error", {
  d <- cohort_fixture(n = 60, gaps = c(50, 100, 150), plant = FALSE, ceiling = FALSE)
  expect_warning(
    legacy_rank(d, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE),
    "smallest useful set"
  )
  # no evidence on set size on mc, so no warning there
  expect_no_warning(quiet_rank(d, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE))
  one <- d[d$speaker == "s01", ]
  expect_error(
    quiet_rank(one, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE),
    "at least two"
  )
  expect_error(quiet_rank(d, c("f1", "f2"), "vowel"), "group_col")
  expect_error(quiet_rank(d, c("f1", "f2"), "vowel", "speaker", margin = 0), "margin")
  expect_error(quiet_rank(d, c("f1", "f2"), "vowel", "speaker", ceiling = 1.5), "ceiling")
})

test_that("rank_contrasts() works on one feature and with multiple grouping columns", {
  d <- cohort_fixture(n = 60, plant = FALSE, ceiling = FALSE)
  r1 <- quiet_rank(d, "f1", "vowel", "speaker", bw_check = FALSE)
  expect_equal(nrow(r1), 8L)
  expect_identical(attr(r1, "protocol")$floors$rank_floor, Inf)
  expect_equal(attr(legacy_rank_small(d, "f1", "vowel", "speaker", bw_check = FALSE),
                    "protocol")$floors$rank_floor, 50)
  d$style <- "read"
  r2 <- quiet_rank(d, c("f1", "f2"), "vowel", c("speaker", "style"), bw_check = FALSE)
  expect_true(all(grepl("speaker=.* \\| style=read", r2$group)))
})

test_that("column subsets of a ranking print as plain tibbles", {
  sub <- ranking_main[ranking_main$group %in% c("plant", "s01"), c("group", "sqrt_jsd", "pillai")]
  out <- paste(capture.output(print(sub)), collapse = "\n")
  expect_false(grepl("phontrast ranking", out))
  expect_match(out, "plant")
  expect_error(phontrast:::.check_ranking(sub), "unmodified result")
})

test_that("print.phontrast_ranking() summarises what was and was not decided", {
  out <- paste(capture.output(print(ranking_main)), collapse = "\n")
  expect_match(out, "phontrast ranking: 10 speakers, 2 features")
  expect_match(out, "mc estimator, Hpi / ks")
  expect_match(out, "2 beyond the ceiling, sqrt\\(JSD\\) >= 0.98")
  expect_match(out, "from 50 tokens per category")
  expect_match(out, "No flag: the margin is not calibrated on mc")
  expect_match(out, "Bandwidth check \\(Hpi x0.5 / x2\\): bw_shift reported; nothing set aside")
  expect_match(out, "sqrt_jsd")

  out_l <- paste(capture.output(print(ranking_legacy)), collapse = "\n")
  expect_match(out_l, "legacy estimator")
  expect_match(out_l, "1 at ceiling")
  expect_match(out_l, "Flagged .* -> plant")
  expect_match(out_l, "Bandwidth check \\(pooled scott.diag x0.5 / x2\\)")
})
