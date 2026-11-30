#' Rank speakers' contrasts by Jensen-Shannon distance and compare them with Pillai (deprecated)
#'
#' \code{rank_contrasts()} is deprecated and will be removed in a future
#' release. Compute the measures with \code{phontrast()}, rank them with
#' \code{percentile_rank()}, and inspect a contrast with
#' \code{inspect_contrast()} instead; the vignette "Ranking speakers'
#' contrasts" shows how (\code{vignette("ranking-contrasts", package =
#' "phontrast")}). Until then it still runs, now on phontrast's consistent
#' estimator (\code{method = "mc"}), and it applies only thresholds that trace
#' to evidence on that estimator.
#'
#' For each speaker (or other unit named by \code{group_col}) it
#' \enumerate{
#'   \item computes Jensen-Shannon distance (\eqn{\sqrt{JSD}}) and the Pillai
#'     trace on the same tokens, and reports the estimated shared probability
#'     mass beside them (\eqn{\sqrt{JSD}} and shared mass come from one kernel
#'     density estimate);
#'   \item ranks the speakers by \eqn{\sqrt{JSD}} and by Pillai on the
#'     percentile-rank scale of \code{percentile_rank()};
#'   \item reports the difference between the two ranks (\code{rank_diff}).
#' }
#' Measurements beyond the \eqn{\sqrt{JSD}} ceiling are set apart, a
#' sample-size floor decides whether a speaker's \eqn{\sqrt{JSD}} rank may be
#' read, and a bandwidth check re-estimates \eqn{\sqrt{JSD}} at half and twice
#' the bandwidth. On the Monte-Carlo estimator no speaker is flagged and the
#' bandwidth check sets no speaker aside, because neither threshold has been
#' calibrated on it; \code{rank_diff} and \code{bw_shift} are reported, and a
#' message says so.
#'
#' @section Why it is deprecated:
#' \code{rank_contrasts()} implemented a protocol (rank by \eqn{\sqrt{JSD}},
#' check against Pillai) whose thresholds came from a simulation study scored
#' with the legacy estimator; that calibration is superseded. Two-dimensional
#' evidence on the Monte-Carlo estimator shows that which measure should do the
#' ranking depends on the kind of difference between the two categories
#' (\file{resolving_power_d2.csv}; see section Evidence). When the categories
#' differ in their means, Pillai tells adjacent separation levels apart at
#' least as often as \eqn{\sqrt{JSD}} in 34 of 35 step-by-sample-size cells: on
#' the hardest step, Pillai's probability of ordering two samples correctly is
#' 0.935 at 100 tokens per category, which \eqn{\sqrt{JSD}} reaches only near
#' 200 (0.957). When they differ in covariance, form two clusters, or are
#' skewed, Pillai cannot tell the levels apart at any sample size (0.467 to
#' 0.537, against 0.5 for chance), while \eqn{\sqrt{JSD}} can (at 100 tokens
#' per category, 0.779 to 0.903, 0.775 to 0.944, and 0.573 to 0.665). A
#' one-call protocol must rank by one measure and check it against the other,
#' and no threshold for that check is calibrated on the Monte-Carlo estimator.
#'
#' @section Estimator:
#' By default \code{rank_contrasts()} uses \code{recommended_estimator(d)}:
#' the Monte-Carlo estimator, with each category's plug-in bandwidth
#' (\code{bw = "Hpi"}) and the \code{"ks"} engine at \code{d <= 4}, and the
#' partial leave-one-out correction. At \code{d = 2} these are the settings of
#' the evidence; elsewhere there is no Monte-Carlo evidence. Through phontrast
#' 2.5.1 \code{rank_contrasts()} used the legacy estimator, which converges to
#' a different, lower quantity than the continuous JSD (see
#' \code{jsd_kde_nd()}). Passing
#' \code{estimator = recommended_estimator(d, method = "legacy")} reproduces a
#' 2.5.1 ranking exactly, with the 2.5.1 floors, margin, ceiling, and
#' bandwidth check (described under each section below as "legacy").
#'
#' @section Ceiling:
#' A measurement with \eqn{\sqrt{JSD} \ge} \code{ceiling} is set apart: its
#' shared mass and Pillai value are reported, but it is excluded from both
#' percentile rankings (\code{at_ceiling = TRUE}, \code{pr_jsd} and
#' \code{pr_pillai} are \code{NA}), and the ranks of the remaining \eqn{k}
#' speakers are computed over those \eqn{k} alone.
#'
#' On the Monte-Carlo estimator the default ceiling is 0.98, the edge of the
#' evidence: the most distinct level of the two-dimensional simulation
#' (different means, best possible accuracy 0.99) has a true \eqn{\sqrt{JSD}}
#' of 0.980, the largest of any simulated level, and \eqn{\sqrt{JSD}} still
#' tells it from the level below (probability of a correct order 0.998 at 50
#' tokens per category and 1.000 from 100). Nothing more distinct was
#' simulated, so no ordering above 0.98 is calibrated. Legacy: 0.99.
#'
#' @section Sample-size floors:
#' The floor is read from the smaller category's token count per speaker
#' (\code{n_min}) and the number of features \code{d}. Below it
#' \code{rank_licensed} is \code{FALSE} and \code{rank_basis} is
#' \code{"pillai"}: order that speaker by Pillai, not by \eqn{\sqrt{JSD}}.
#'
#' On the Monte-Carlo estimator, ranking by \eqn{\sqrt{JSD}} is licensed from
#' 50 tokens per category at \code{d = 2}: from 50 tokens per category the
#' mean \eqn{\sqrt{JSD}} rises at every step between the simulation's eight
#' separation levels, in all four kinds of difference, while at 20 it falls
#' once (skewed, level 7 to 8). The floor is where the simulation recovers the
#' average ordering of its levels; it does not guarantee an accurate ranking of
#' an individual speaker. At any other \code{d}, \code{d = 1} included, there
#' is no Monte-Carlo evidence, so no \eqn{\sqrt{JSD}} rank is licensed and a
#' message says so. No flag is issued at any \code{d}, so \code{flag} is
#' \code{NA} and \code{flag_licensed} is \code{FALSE}.
#'
#' Legacy: ranking from 50 tokens per category at \code{d <= 2}, 200 at
#' \code{d = 3} or \code{4}, and 500 at \code{d = 5} to \code{8}, none above;
#' the flag (\code{abs(rank_diff) >= margin}) from 100 at \code{d <= 2} and 200
#' at \code{d = 3} or \code{4}, never from \code{d = 5}, and never when
#' \code{d >= 2 * n_min}; and a warning when fewer than eight speakers are
#' ranked.
#'
#' @section Bandwidth check:
#' With \code{bw_check = TRUE} (the default) \eqn{\sqrt{JSD}} is recomputed
#' with the same estimator at half and at twice a bracket bandwidth, the two
#' re-estimates are ranked over the same speakers, and \code{bw_shift} is the
#' percentile-rank change between them.
#'
#' On the Monte-Carlo estimator the bracket is half and twice each category's
#' own plug-in bandwidth (\code{estimator$bracket_bw = "same"}), the design of
#' the two-dimensional bandwidth experiment. In that experiment, at 100 tokens
#' per category, halving or doubling the bandwidth never reversed the order of
#' the mean \eqn{\sqrt{JSD}} across the eight levels of any kind of
#' difference, but it moved the average bias by 0.042 to 0.189. That supports
#' reporting the bracket, not a cut-off for an individual speaker's rank
#' shift, so nothing is set aside (\code{sign_change} and \code{set_aside} are
#' \code{NA}).
#'
#' Legacy: the bracket is half and twice one diagonal Scott bandwidth selected
#' on the pooled pair (\code{bracket_bw = "scott.pooled"}; \code{"scott.diag"}
#' selects it per category); a measurement is set aside when
#' \code{abs(bw_shift) >= margin}, or when a flagged rank difference changes
#' sign between the halved and the doubled bandwidth (\code{sign_change}).
#'
#' @section Evidence:
#' Every threshold applied on the Monte-Carlo estimator traces to these files
#' of the lab repository \code{berrygrant/lab-agents}, commit \code{91182f09}
#' (branch \code{p-phontrast-methods/after-jasa-reject}), under
#' \code{projects/p-phontrast-methods/analysis/labphon_sim/output/}. They were
#' computed with phontrast 2.5.0's Monte-Carlo estimator, per-category
#' \code{ks::Hpi}, and the partial leave-one-out correction, at \code{d = 2}:
#' four kinds of difference, eight levels each, 20 to 500 tokens per category,
#' 1,000 samples per setting.
#' \describe{
#'   \item{\file{summary_d2.csv} (sha256 \code{05257f40...})}{Rank floor:
#'     the \eqn{\sqrt{JSD}} rows, column \code{mean} by \code{kind},
#'     \code{tokens_per_vowel}, and \code{level}; the one fall is
#'     \code{Skewed}, 20 tokens, level 7 to 8 (0.4300 to 0.4284). Ceiling: the
#'     \eqn{\sqrt{JSD}} row \code{Different means}, level 8
#'     (\code{best_accuracy} 0.99, \code{true_value} 0.9800697).}
#'   \item{\file{resolving_power_d2.csv} (sha256 \code{8e6c6441...})}{Ceiling:
#'     \code{Different means}, \eqn{\sqrt{JSD}}, levels 7 and 8,
#'     \code{p_higher}. The comparison with Pillai in section Why it is
#'     deprecated: the Pillai and \eqn{\sqrt{JSD}} rows of every kind.}
#'   \item{\file{bandwidth_d2.csv} (sha256 \code{1f1e4ae7...})}{Bandwidth
#'     check: the \eqn{\sqrt{JSD}} rows, columns \code{steps_out_of_order}
#'     (0 in every row) and \code{bias_range}.}
#'   \item{\file{selfcorrection_d2.csv} (sha256 \code{5140967a...})}{The
#'     partial leave-one-out correction of \code{recommended_estimator()}.}
#' }
#' The 0.25 margin of 2.5.1 was calibrated on a legacy null distribution of
#' rank differences, and there is no Monte-Carlo counterpart; no evidence
#' covers any dimensionality but two.
#'
#' @param data Data frame with the speaker, category, and feature columns.
#' @param features Character vector of numeric feature columns.
#' @param category_col String; column giving the two categories of the
#'   contrast (for example the two vowels).
#' @param group_col Character vector of one or more columns identifying the
#'   speakers (or other units) to rank. Required: one speaker measured once on
#'   one contrast gives nothing to rank.
#' @param margin Legacy estimator only: the inspection margin on the
#'   percentile-rank scale (the flag is raised when
#'   \code{abs(rank_diff) >= margin}, and the bandwidth check sets a
#'   measurement aside when its rank moves by \code{margin} or more).
#'   \code{NULL} (default) takes 0.25, the 2.5.1 value. On the Monte-Carlo
#'   estimator no margin is calibrated, so none is applied.
#' @param ceiling \eqn{\sqrt{JSD}} at or above which a measurement is set
#'   apart from the rankings. \code{NULL} (default) takes the estimator's
#'   value: 0.98 on the Monte-Carlo estimator (see section Ceiling), 0.99 on
#'   the legacy estimator.
#' @param bw_check Logical; run the bandwidth check (default \code{TRUE}).
#' @param estimator Kernel estimator settings: a list with elements
#'   \code{method}, \code{bw}, \code{engine}, \code{eval_on}, \code{eval_n},
#'   \code{loo}, and \code{bracket_bw} as returned by
#'   \code{recommended_estimator()}. Defaults to
#'   \code{recommended_estimator(length(features))}, the Monte-Carlo settings.
#'   \code{bw}, \code{engine}, \code{eval_n}, and \code{loo} are required; a
#'   list without \code{method} takes \code{"mc"}, without \code{eval_on}
#'   \code{"pooled"}, and without \code{bracket_bw} \code{"same"} under
#'   \code{"mc"} and \code{"scott.pooled"} under \code{"legacy"}.
#'   \code{eval_on} applies under \code{"legacy"} only and \code{loo} under
#'   \code{"mc"} only.
#' @param min_tokens Minimum tokens in the smaller category for a speaker to be
#'   measured at all (default 10). Speakers below it, or without exactly two
#'   observed categories, are left out with a message; the floors above are
#'   applied to the speakers that remain.
#' @param eval_seed Optional integer seed used when \code{estimator$eval_n}
#'   subsamples the evaluation points; makes the estimates reproducible.
#' @param chunk_size Chunk size for \code{engine = "fast_diag"}.
#'
#' @return A tibble of class \code{"phontrast_ranking"}, one row per measured
#'   speaker, sorted by \code{sqrt_jsd} (largest first), with columns
#'   \code{group}, \code{n_tokens}, \code{n_min}, \code{sqrt_jsd},
#'   \code{pillai}, \code{shared_mass}, \code{at_ceiling}, \code{pr_jsd},
#'   \code{pr_pillai}, \code{rank_diff} (\code{pr_jsd - pr_pillai}),
#'   \code{flag}, \code{rank_licensed}, \code{flag_licensed},
#'   \code{rank_basis}, and, with \code{bw_check = TRUE},
#'   \code{sqrt_jsd_half}, \code{sqrt_jsd_double}, \code{bw_shift},
#'   \code{sign_change}, and \code{set_aside}. The settings, the thresholds
#'   applied (\code{calibration}, with the evidence each comes from), and the
#'   cleaned tokens the ranking was computed from are attached as
#'   \code{attr(x, "protocol")} (so \code{inspect_contrast()} can redraw a
#'   speaker without the original data); \code{print()} summarizes them.
#'   \code{plot()} and \code{ggplot2::autoplot()} draw the rank-agreement plot.
#'
#' @seealso \code{phontrast()}, \code{percentile_rank()},
#'   \code{inspect_contrast()}, \code{recommended_estimator()},
#'   \code{jsd_kde_nd()}.
#'
#' @examples
#' set.seed(2026)
#' gaps <- c(30, 60, 90, 120, 150, 180, 210, 240)
#' cohort <- do.call(rbind, lapply(seq_along(gaps), function(i) {
#'   data.frame(
#'     speaker = sprintf("s%02d", i),
#'     vowel = rep(c("ih", "eh"), each = 50),
#'     f1 = c(rnorm(50, 500, 55), rnorm(50, 500 + gaps[i], 55)),
#'     f2 = c(rnorm(50, 1900, 120), rnorm(50, 1900 - gaps[i], 120))
#'   )
#' }))
#'
#' # The replacement: the measures from phontrast(), ranked with percentile_rank()
#' m <- phontrast(cohort, c("f1", "f2"), "vowel", group_col = "speaker",
#'                metrics = c("js_distance", "pillai"), progress = FALSE)
#' m$pr_pillai <- percentile_rank(m$pillai)
#' m$pr_jsd <- percentile_rank(m$js_distance)
#'
#' # The deprecated one-call version (warns)
#' ranking <- suppressWarnings(
#'   rank_contrasts(cohort, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE)
#' )
#' ranking
#' @export
rank_contrasts <- function(data,
                           features,
                           category_col,
                           group_col,
                           margin = NULL,
                           ceiling = NULL,
                           bw_check = TRUE,
                           estimator = recommended_estimator(length(features)),
                           min_tokens = 10,
                           eval_seed = NULL,
                           chunk_size = 1000L) {
  .Deprecated(
    msg = paste0(
      "rank_contrasts() is deprecated and will be removed in a future release. ",
      "Compute the measures with phontrast(), rank them with percentile_rank(), ",
      "and inspect a contrast with inspect_contrast(); see ",
      "vignette(\"ranking-contrasts\", package = \"phontrast\")."
    )
  )
  if (missing(group_col) || is.null(group_col)) {
    stop(
      "`group_col` is required: rank_contrasts() ranks the speakers (or other ",
      "units) named by `group_col`.",
      call. = FALSE
    )
  }
  .validate_metric_inputs(data, features, category_col, group_col)
  group_col <- .check_group_cols(group_col)
  .check_bool(bw_check, "bw_check")
  .check_positive_count(min_tokens, "min_tokens")
  if (!is.null(margin)) .check_unit_fraction(margin, "margin")
  if (!is.null(ceiling)) .check_unit_fraction(ceiling, "ceiling")
  .check_positive_count(chunk_size, "chunk_size")
  est <- .check_estimator_spec(estimator)
  d <- length(features)
  cal <- .protocol_calibration(d, est$method)
  legacy <- identical(est$method, "legacy")
  margin_supplied <- !is.null(margin)
  if (is.null(margin)) margin <- cal$margin
  if (is.null(ceiling)) ceiling <- cal$ceiling
  floors <- cal[c("d", "rank_floor", "flag_floor", "calibrated", "calibrated_at",
                  "ordering_only")]
  min_per_category <- max(min_tokens, .kde_min_category_tokens(d))

  df <- .metric_data(data, c(group_col, category_col, features))
  .check_numeric_features(df, features)
  groups <- .split_groups(df, group_col)

  rows <- lapply(groups, function(df_g) {
    .rank_contrasts_one(
      df_g = df_g, features = features, category_col = category_col,
      group_col = group_col, est = est, bw_check = bw_check,
      min_per_category = min_per_category, eval_seed = eval_seed,
      chunk_size = chunk_size
    )
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL

  dropped <- out[!out$measured, , drop = FALSE]
  out <- out[out$measured, , drop = FALSE]
  if (nrow(dropped)) {
    message(
      "rank_contrasts(): ", nrow(dropped), " group(s) with fewer than ",
      min_per_category, " tokens in a category, or without exactly two observed ",
      "categories, were not measured: ", paste(dropped$group, collapse = ", "), "."
    )
  }
  if (nrow(out) < 2L) {
    stop(
      "rank_contrasts() needs at least two measured groups to rank; got ",
      nrow(out), ". One speaker measured once on one contrast gives nothing to rank.",
      call. = FALSE
    )
  }
  n_failed <- sum(is.na(out$sqrt_jsd) | is.na(out$pillai))
  if (n_failed) {
    warning(
      "rank_contrasts(): ", n_failed, " of ", nrow(out),
      " group(s) could not be fully estimated and carry NA.",
      call. = FALSE
    )
  }

  # ---- Percentile ranks over the speakers below the ceiling ----------------
  out$at_ceiling <- !is.na(out$sqrt_jsd) & out$sqrt_jsd >= ceiling
  out$pr_jsd <- percentile_rank(out$sqrt_jsd, exclude = out$at_ceiling)
  out$pr_pillai <- percentile_rank(out$pillai, exclude = out$at_ceiling)
  out$rank_diff <- out$pr_jsd - out$pr_pillai
  k <- sum(!is.na(out$pr_jsd))

  # ---- Licensing ------------------------------------------------------------
  out$rank_licensed <- out$n_min >= floors$rank_floor
  out$flag_licensed <- out$n_min >= floors$flag_floor & .flag_defined(d, out$n_min)
  out$rank_basis <- ifelse(out$rank_licensed, "sqrt_jsd", "pillai")

  # ---- The agreement flag: legacy only (no Monte-Carlo calibration) --------
  out$flag <- if (legacy) {
    ifelse(out$flag_licensed, abs(out$rank_diff) >= margin, NA)
  } else {
    rep(NA, nrow(out))
  }

  # ---- Bandwidth check ------------------------------------------------------
  if (bw_check) {
    pr_half <- percentile_rank(out$sqrt_jsd_half, exclude = out$at_ceiling)
    pr_double <- percentile_rank(out$sqrt_jsd_double, exclude = out$at_ceiling)
    out$bw_shift <- pr_half - pr_double
    if (legacy) {
      diff_half <- pr_half - out$pr_pillai
      diff_double <- pr_double - out$pr_pillai
      out$sign_change <- out$flag %in% TRUE & (diff_half * diff_double < 0) %in% TRUE
      out$set_aside <- abs(out$bw_shift) >= margin | out$sign_change
    } else {
      out$sign_change <- rep(NA, nrow(out))
      out$set_aside <- rep(NA, nrow(out))
    }
  } else {
    out$sqrt_jsd_half <- NULL
    out$sqrt_jsd_double <- NULL
  }

  if (legacy && k < 8L) {
    warning(
      "rank_contrasts(): only ", k, " speakers enter the ranking; eight is the ",
      "smallest useful set (the calibration used sets of 32).",
      call. = FALSE
    )
  }
  if (!legacy) {
    message(.uncalibrated_message(d, bw_check, margin_supplied))
  }

  out$measured <- NULL
  out <- out[order(-out$sqrt_jsd, na.last = TRUE), , drop = FALSE]
  rownames(out) <- NULL
  first <- c("group", "n_tokens", "n_min", "sqrt_jsd", "pillai", "shared_mass",
             "at_ceiling", "pr_jsd", "pr_pillai", "rank_diff", "flag",
             "rank_licensed", "flag_licensed", "rank_basis")
  out <- out[, c(first, setdiff(names(out), first)), drop = FALSE]
  out <- tibble::as_tibble(out)

  attr(out, "protocol") <- list(
    features = features, d = d, category_col = category_col,
    group_col = group_col, k = k, n_ceiling = sum(out$at_ceiling),
    n_dropped = nrow(dropped), margin = margin, ceiling = ceiling,
    estimator = est, bw_check = bw_check, floors = floors,
    calibration = cal, eval_seed = eval_seed, data = df
  )
  class(out) <- unique(c("phontrast_ranking", class(out)))
  out
}

# The rule-2 message: what rank_contrasts() does not decide on the Monte-Carlo
# estimator, and why.
.uncalibrated_message <- function(d, bw_check, margin_supplied) {
  parts <- c(
    "rank_contrasts(): on the mc estimator no speaker is flagged",
    if (bw_check) " and the bandwidth check sets no speaker aside",
    ": the margin is not calibrated on mc (rank_diff",
    if (bw_check) " and bw_shift are" else " is",
    " reported",
    if (margin_supplied) "; the supplied `margin` is not applied",
    ")."
  )
  if (d != 2L) {
    parts <- c(
      parts,
      sprintf(
        paste0(" No sqrt(JSD) rank is licensed at d = %d: the mc evidence covers ",
               "d = 2 only, so rank_basis is \"pillai\" for every speaker."),
        d
      )
    )
  }
  paste(parts, collapse = "")
}

# One speaker: sqrt(JSD) and shared mass from a single kernel pass, Pillai on
# the same tokens, and the two bandwidth-check re-estimates.
.rank_contrasts_one <- function(df_g, features, category_col, group_col, est,
                                bw_check, min_per_category, eval_seed,
                                chunk_size) {
  counts <- .observed_category_counts(df_g[[category_col]])
  n_min <- if (length(counts)) min(as.integer(counts)) else 0L
  row <- data.frame(
    group = .group_label(df_g, group_col),
    n_tokens = nrow(df_g),
    n_min = n_min,
    sqrt_jsd = NA_real_,
    pillai = NA_real_,
    shared_mass = NA_real_,
    sqrt_jsd_half = NA_real_,
    sqrt_jsd_double = NA_real_,
    measured = FALSE,
    stringsAsFactors = FALSE
  )
  if (length(counts) != 2L || n_min < min_per_category) {
    return(row)
  }
  row$measured <- TRUE

  kernel_sqrt_jsd <- function(bw, bw_scale, pool_bw = FALSE, with_overlap = FALSE) {
    .protocol_kernel(
      df_g = df_g, features = features, category_col = category_col, est = est,
      bw = bw, bw_scale = bw_scale, pool_bw = pool_bw, eval_seed = eval_seed,
      chunk_size = chunk_size, with_overlap = with_overlap
    )
  }

  main <- kernel_sqrt_jsd(est$bw, 1, with_overlap = TRUE)
  row$sqrt_jsd <- main$sqrt_jsd
  row$shared_mass <- main$shared_mass
  row$pillai <- tryCatch(
    pillai_overlap(df_g, features, category_col)$pillai,
    error = function(e) NA_real_
  )
  if (bw_check) {
    br <- .bracket_bandwidth(est)
    row$sqrt_jsd_half <- kernel_sqrt_jsd(br$bw, 0.5, br$pool_bw)$sqrt_jsd
    row$sqrt_jsd_double <- kernel_sqrt_jsd(br$bw, 2, br$pool_bw)$sqrt_jsd
  }
  row
}

# The bandwidth rule the bandwidth check scales by 0.5 and 2: the estimator's
# own rule, per category ("same", the design of bandwidth_d2.csv), or a
# diagonal Scott bandwidth, pooled over the pair ("scott.pooled", 2.5.1) or
# per category ("scott.diag").
.bracket_bandwidth <- function(est) {
  if (identical(est$bracket_bw, "same")) {
    list(bw = est$bw, pool_bw = FALSE)
  } else {
    list(bw = "scott.diag", pool_bw = identical(est$bracket_bw, "scott.pooled"))
  }
}

# sqrt(JSD), and with `with_overlap = TRUE` shared mass, for one speaker's pair
# under the estimator `est` (as validated by .check_estimator_spec()), at
# bandwidth rule `bw` times `bw_scale`, with the bandwidth pooled over the pair
# when `pool_bw = TRUE`. Shared by rank_contrasts() and inspect_contrast() so
# that the panels' annotations are the ranking's own numbers. NA where the
# estimate fails.
.protocol_kernel <- function(df_g, features, category_col, est, bw,
                             bw_scale = 1, pool_bw = FALSE, eval_seed = NULL,
                             chunk_size = 1000L, with_overlap = FALSE,
                             metric = "rank_contrasts()") {
  tryCatch(
    if (identical(est$method, "legacy")) {
      dens <- .kde_density_pair(
        data = df_g, features = features, category_col = category_col,
        bw = bw, eval_on = est$eval_on, eval_n = est$eval_n,
        eval_seed = eval_seed, engine = est$engine, chunk_size = chunk_size,
        metric = metric, bw_scale = bw_scale, pool_bw = pool_bw
      )
      list(
        sqrt_jsd = sqrt(jsd(dens$p, dens$q)),
        shared_mass = if (with_overlap) .overlap_legacy(dens) else NA_real_
      )
    } else {
      mc <- .kde_mc_pair(
        data = df_g, features = features, category_col = category_col,
        bw = bw, eval_n = est$eval_n, eval_seed = eval_seed,
        engine = est$engine, chunk_size = chunk_size, metric = metric,
        bw_scale = bw_scale, pool_bw = pool_bw
      )
      list(
        sqrt_jsd = sqrt(.jsd_mc(mc, loo = est$loo)),
        shared_mass = if (with_overlap) .overlap_mc(mc) else NA_real_
      )
    },
    error = function(e) list(sqrt_jsd = NA_real_, shared_mass = NA_real_)
  )
}

# The agreement test is undefined when dimensionality outruns the sample
# (d >= 2n): Pillai's within-class error matrix has no full rank left.
.flag_defined <- function(d, n_min) {
  d < 2 * n_min
}

.check_unit_fraction <- function(x, arg) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x <= 0 || x > 1) {
    stop("`", arg, "` must be a single number in (0, 1].", call. = FALSE)
  }
  invisible(x)
}

.check_estimator_spec <- function(estimator) {
  needed <- c("bw", "engine", "eval_n", "loo")
  if (!is.list(estimator) || !all(needed %in% names(estimator))) {
    stop(
      "`estimator` must be a list with elements `bw`, `engine`, `eval_n`, and ",
      "`loo` (and optionally `method`, `eval_on`, and `bracket_bw`), as returned ",
      "by recommended_estimator().",
      call. = FALSE
    )
  }
  # A list without `method` takes the default estimator, "mc"; without
  # `bracket_bw`, the bracket that goes with its method.
  if (is.null(estimator$method)) estimator$method <- "mc"
  .check_estimator_choice(estimator$method, "method", c("mc", "legacy"))
  if (is.null(estimator$eval_on)) estimator$eval_on <- "pooled"
  if (is.null(estimator$bracket_bw)) {
    estimator$bracket_bw <- if (identical(estimator$method, "mc")) "same" else "scott.pooled"
  }
  bw <- estimator$bw
  .check_estimator_choice(bw, "bw", c("Hpi", "Hscv", "Hpi.diag", "scott.diag"))
  engine <- .match_kde_engine(estimator$engine)
  .check_estimator_choice(
    estimator$eval_on, "eval_on", c("pooled", "group1", "group2", "pooled_sample")
  )
  if (!is.null(estimator$eval_n)) {
    .check_positive_count(estimator$eval_n, "estimator$eval_n")
  } else if (identical(estimator$eval_on, "pooled_sample")) {
    stop(
      "`estimator$eval_n` must be supplied when `estimator$eval_on` is ",
      "\"pooled_sample\".",
      call. = FALSE
    )
  }
  .check_bool(estimator$loo, "estimator$loo")
  .check_estimator_choice(
    estimator$bracket_bw, "bracket_bw", c("same", "scott.pooled", "scott.diag")
  )
  list(
    method = estimator$method, bw = bw, engine = engine,
    eval_on = estimator$eval_on, eval_n = estimator$eval_n,
    loo = estimator$loo, bracket_bw = estimator$bracket_bw
  )
}

.check_estimator_choice <- function(x, name, choices) {
  if (!is.character(x) || length(x) != 1L || is.na(x) || !x %in% choices) {
    stop(
      "`estimator$", name, "` must be one of ",
      paste0("\"", choices, "\"", collapse = ", "), ".",
      call. = FALSE
    )
  }
  invisible(x)
}

# ---- Thresholds ---------------------------------------------------------------
#
# Every threshold rank_contrasts() applies on method = "mc" traces to the
# two-dimensional evidence in berrygrant/lab-agents @ 91182f09 (branch
# p-phontrast-methods/after-jasa-reject),
# projects/p-phontrast-methods/analysis/labphon_sim/output/:
#
# - rank_floor = 50 at d = 2: summary_d2.csv, the sqrt(JSD) rows (sha256
#   05257f40e60b860d84fd608545f0bc2b3bbdc5929d70551e19b1e86f688675ab). The mean
#   rises at each of the 7 steps between the 8 levels in all four kinds at
#   tokens_per_vowel = 50, 100, 200 and 500; at 20 it falls once (kind "Skewed",
#   level 7 to 8: 0.4300 to 0.4284).
# - ceiling = 0.98: summary_d2.csv, sqrt(JSD), kind "Different means", level 8
#   (best_accuracy 0.99, true_value 0.9800697), the largest true sqrt(JSD) of any
#   simulated level (the other kinds reach 0.864, 0.690 and 0.419); and
#   resolving_power_d2.csv (sha256
#   8e6c6441ca2eba893a27a83d50848b1631847c20c824612cd89957a759610419),
#   "Different means", sqrt(JSD), levels 7 vs 8: p_higher 0.998 at 50 tokens per
#   vowel and 1.000 at 100 to 500. Nothing beyond level 8 was simulated.
# - bandwidth check, reported without a set-aside rule: bandwidth_d2.csv (sha256
#   1f1e4ae7bfe270b0f1796f25b91ca329c770672f839306b9359ad5a159e11621), the
#   sqrt(JSD) rows: steps_out_of_order = 0 at multipliers 0.5, 1 and 2 in every
#   kind (100 tokens per vowel), bias_range 0.042 to 0.189.
#
# Not calibrated on mc (rule: license no sqrt(JSD) rank, issue no flag, say so):
# the margin (0.25 in 2.5.1, calibrated on a legacy discordance null), hence the
# flag and the bandwidth set-aside; and every d other than 2, d = 1 included.
#
# The legacy values are those of phontrast 2.5.1, kept so its results can be
# reproduced; their calibration (the JASA-era simulation study) is superseded.
.protocol_calibration <- function(d, method = c("mc", "legacy")) {
  method <- match.arg(method)
  d <- as.integer(d)
  if (identical(method, "mc")) {
    calibrated <- d == 2L
    return(list(
      d = d,
      method = "mc",
      rank_floor = if (calibrated) 50 else Inf,
      flag_floor = Inf,
      calibrated = calibrated,
      calibrated_at = if (calibrated) 2L else NA_integer_,
      ordering_only = FALSE,
      ceiling = 0.98,
      margin = NA_real_,
      flag_calibrated = FALSE,
      set_aside_calibrated = FALSE,
      evidence = c(
        source = paste(
          "berrygrant/lab-agents @ 91182f09,",
          "projects/p-phontrast-methods/analysis/labphon_sim/output/"
        ),
        rank_floor = if (calibrated) {
          paste(
            "summary_d2.csv, sqrt(JSD) rows: mean in order across all 8 levels in",
            "all 4 kinds from 50 tokens per vowel; one step out of order at 20"
          )
        } else {
          sprintf("none: no mc evidence at d = %d (evidence covers d = 2 only)", d)
        },
        ceiling = paste(
          "summary_d2.csv, sqrt(JSD), Different means, level 8: true value 0.980,",
          "the most distinct simulated level; resolving_power_d2.csv, levels 7 vs 8:",
          "p_higher >= 0.998 from 50 tokens per vowel"
        ),
        flag = "none: the margin has no mc calibration",
        bandwidth_check = paste(
          "bandwidth_d2.csv, sqrt(JSD) rows: no level out of order at 0.5x or 2x",
          "the plug-in bandwidth; supports reporting the bracket, not a set-aside rule"
        )
      )
    ))
  }
  base <- list(d = d, method = "legacy", ceiling = 0.99, margin = 0.25,
               flag_calibrated = TRUE, set_aside_calibrated = TRUE, calibrated = FALSE,
               evidence = c(source = paste(
                 "phontrast 2.5.1 (JASA-era simulation study, superseded);",
                 "kept to reproduce 2.5.1 results"
               )))
  floors <- if (d <= 2L) {
    list(rank_floor = 50, flag_floor = 100, calibrated_at = 2L, ordering_only = FALSE)
  } else if (d <= 4L) {
    list(rank_floor = 200, flag_floor = 200, calibrated_at = 4L, ordering_only = FALSE)
  } else if (d <= 8L) {
    list(rank_floor = 500, flag_floor = Inf, calibrated_at = 8L, ordering_only = FALSE)
  } else {
    list(rank_floor = Inf, flag_floor = Inf, calibrated_at = NA_integer_,
         ordering_only = TRUE)
  }
  c(base[c("d", "method")], floors, base[setdiff(names(base), c("d", "method"))])
}

#' Sample-size floors of the ranking protocol (deprecated)
#'
#' The token floors per category from which \code{rank_contrasts()} licenses a
#' \eqn{\sqrt{JSD}} ranking and the Pillai--\eqn{\sqrt{JSD}} agreement flag,
#' by number of features \code{d} and estimator. Deprecated together with
#' \code{rank_contrasts()}.
#'
#' On the Monte-Carlo estimator (\code{method = "mc"}, the default) the
#' \eqn{\sqrt{JSD}} rank floor is 50 tokens per category at \code{d = 2},
#' where the two-dimensional simulation recovers the average ordering of its
#' separation levels in all four kinds of difference (see the Evidence section
#' of \code{rank_contrasts()}). There is no Monte-Carlo evidence at any other
#' dimensionality, \code{d = 1} included, so no rank is licensed there
#' (\code{rank_floor = Inf}, \code{calibrated = FALSE}), and no flag is
#' calibrated at any (\code{flag_floor = Inf}).
#'
#' \code{method = "legacy"} returns the floors of phontrast 2.5.1, from the
#' superseded JASA-era study, to reproduce its results: ranking from 50 tokens
#' per category at \code{d <= 2}, 200 at \code{d = 3, 4}, 500 at \code{d = 5}
#' to \code{8}, and none above eight dimensions (ordering evidence only); the
#' flag from 100 at \code{d <= 2} and 200 at \code{d = 3, 4}, and never from
#' \code{d = 5}.
#'
#' @param d Positive integer; the number of features.
#' @param method \code{"mc"} (default) or \code{"legacy"}.
#'
#' @return A list with \code{d}; \code{method}; \code{rank_floor}, the tokens
#'   per category from which ranking by \eqn{\sqrt{JSD}} is licensed
#'   (\code{Inf}: never); \code{flag_floor}, the tokens per category from which
#'   the agreement flag may be read (\code{Inf}: never); \code{calibrated},
#'   \code{TRUE} only where the rank floor rests on Monte-Carlo evidence;
#'   \code{calibrated_at}, the dimensionality the floors come from; and
#'   \code{ordering_only}, \code{TRUE} for the legacy floors above eight
#'   dimensions.
#'
#' @examples
#' suppressWarnings(protocol_floors(2))
#' suppressWarnings(protocol_floors(2, method = "legacy"))$flag_floor
#' @export
protocol_floors <- function(d, method = c("mc", "legacy")) {
  .Deprecated(
    msg = paste(
      "protocol_floors() is deprecated, together with rank_contrasts(), and will",
      "be removed in a future release."
    )
  )
  if (!is.numeric(d) || length(d) != 1L || !is.finite(d) || d < 1 || d != round(d)) {
    stop("`d` must be a single positive integer (the number of features).", call. = FALSE)
  }
  method <- match.arg(method)
  cal <- .protocol_calibration(as.integer(d), method)
  cal[c("d", "method", "rank_floor", "flag_floor", "calibrated", "calibrated_at",
        "ordering_only")]
}

# Columns every rank_contrasts() result carries (the bandwidth-check columns
# are optional); the print and plot methods refuse objects without them.
.ranking_required_cols <- function() {
  c("group", "n_tokens", "n_min", "sqrt_jsd", "pillai", "shared_mass",
    "at_ceiling", "pr_jsd", "pr_pillai", "rank_diff", "flag",
    "rank_licensed", "flag_licensed", "rank_basis")
}

#' @export
print.phontrast_ranking <- function(x, ...) {
  p <- attr(x, "protocol")
  if (is.null(p) || !all(.ranking_required_cols() %in% names(x))) {
    # A column subset (or a hand-built object) no longer carries the protocol
    # columns the header reads; print it as the plain tibble it now is.
    y <- x
    class(y) <- setdiff(class(y), "phontrast_ranking")
    attr(y, "protocol") <- NULL
    return(print(y, ...))
  }
  fmt_floor <- function(f) if (is.finite(f)) format(f) else "none"
  est <- p$estimator
  cat(sprintf(
    "<phontrast ranking: %d speaker%s, %d feature%s (%s)>\n",
    nrow(x), if (nrow(x) == 1L) "" else "s", p$d, if (p$d == 1L) "" else "s",
    paste(p$features, collapse = ", ")
  ))
  legacy <- identical(est$method, "legacy")
  # legacy evaluates both densities at one shared point set (eval_on); mc
  # evaluates each category at its own tokens
  eval_set <- if (!legacy) {
    ""
  } else if (est$eval_on %in% c("pooled", "pooled_sample")) {
    "pooled "
  } else {
    paste0(est$eval_on, " ")
  }
  cat(sprintf(
    "sqrt(JSD), Pillai, and shared mass from the same tokens; kernel: %s estimator, %s / %s, %s, %s.\n",
    est$method, est$bw, est$engine,
    if (is.null(est$eval_n)) {
      paste0("all ", eval_set, "tokens")
    } else {
      paste0(est$eval_n, " ", eval_set, "evaluation tokens")
    },
    if (legacy) "no leave-one-out" else if (isTRUE(est$loo)) "leave-one-out on" else "leave-one-out off"
  ))
  if (legacy) {
    cat(sprintf(
      "Ranked: %d%s. Floors at d = %d (legacy, phontrast 2.5.1): rank from %s, flag from %s tokens per category%s.\n",
      p$k,
      if (p$n_ceiling) sprintf(" (%d at ceiling, sqrt(JSD) >= %s)", p$n_ceiling, format(p$ceiling)) else "",
      p$d, fmt_floor(p$floors$rank_floor), fmt_floor(p$floors$flag_floor),
      if (isTRUE(p$floors$ordering_only)) "; above eight dimensions: ordering evidence only" else ""
    ))
    below_rank <- sum(!x$rank_licensed)
    unread <- sum(is.na(x$flag) & !x$at_ceiling)
    flagged <- x$group[x$flag %in% TRUE]
    cat(sprintf(
      "Below rank floor (rank with Pillai): %d. Flag not readable: %d. Flagged (|rank_diff| >= %s): %d%s.\n",
      below_rank, unread, format(p$margin), length(flagged),
      if (length(flagged)) paste0(" -> ", paste(flagged, collapse = ", ")) else ""
    ))
  } else {
    cat(sprintf(
      "Ranked: %d%s. sqrt(JSD) rank at d = %d: %s. No flag: the margin is not calibrated on mc.\n",
      p$k,
      if (p$n_ceiling) sprintf(" (%d beyond the ceiling, sqrt(JSD) >= %s)", p$n_ceiling, format(p$ceiling)) else "",
      p$d,
      if (is.finite(p$floors$rank_floor)) {
        sprintf("from %s tokens per category", format(p$floors$rank_floor))
      } else {
        "not licensed (no mc evidence at this d)"
      }
    ))
    cat(sprintf("Below rank floor (rank with Pillai): %d.\n", sum(!x$rank_licensed)))
  }
  if (isTRUE(p$bw_check)) {
    br <- .bracket_bandwidth(est)
    bracket <- sprintf(
      "%s%s x0.5 / x2", if (isTRUE(br$pool_bw)) "pooled " else "", br$bw
    )
    if (legacy) {
      aside <- x$group[x$set_aside %in% TRUE]
      cat(sprintf(
        "Bandwidth check (%s): %d set aside%s.\n",
        bracket, length(aside),
        if (length(aside)) paste0(" -> ", paste(aside, collapse = ", ")) else ""
      ))
    } else {
      cat(sprintf(
        "Bandwidth check (%s): bw_shift reported; nothing set aside (not calibrated on mc).\n",
        bracket
      ))
    }
  } else {
    cat("Bandwidth check not run (bw_check = FALSE).\n")
  }
  if (p$n_dropped) {
    cat(sprintf("Not measured (too few tokens or not two categories): %d.\n", p$n_dropped))
  }
  cat("\n")
  y <- x
  class(y) <- setdiff(class(y), "phontrast_ranking")
  attr(y, "protocol") <- NULL
  print(y, ...)
  invisible(x)
}
