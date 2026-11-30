#' Kernel estimator settings by dimensionality
#'
#' Returns a kernel-density estimator configuration for \code{d} features: the
#' Monte-Carlo estimator (\code{method = "mc"}, the default) on which the
#' two-dimensional evidence behind \code{rank_contrasts()} was computed, or, with
#' \code{method = "legacy"}, exactly the settings phontrast 2.5.1 used, so that
#' its results can be reproduced.
#'
#' @section The Monte-Carlo settings:
#' Each category's density is a Gaussian kernel density estimate, and
#' \eqn{\sqrt{JSD}} is averaged over each category's own tokens with the
#' partial leave-one-out correction (\code{loo = TRUE}); see
#' \code{jsd_kde_nd()}. This is the consistent estimator of the continuous
#' divergence. The bandwidth rule and engine switch with \code{d}:
#'
#' \describe{
#'   \item{\code{d <= 4}}{Plug-in bandwidth selected per category
#'     (\code{bw = "Hpi"}), the \code{"ks"} engine, every token evaluated.}
#'   \item{\code{d >= 5}}{Diagonal Scott bandwidth (\code{bw = "scott.diag"})
#'     and the \code{"fast_diag"} engine, because plug-in selection is
#'     impractical there; every token evaluated.}
#' }
#'
#' Only \code{d = 2} is calibrated (\code{calibrated = TRUE}). The
#' two-dimensional simulation evidence used exactly these settings: per-vowel
#' \code{ks::Hpi}, \code{method = "mc"}, and the partial leave-one-out
#' correction (lab repository \code{berrygrant/lab-agents}, commit
#' \code{91182f09}, \code{projects/p-phontrast-methods/analysis/labphon_sim/},
#' \file{README.md}, section "How \eqn{\sqrt{JSD}} and OVL are estimated").
#' Among the three self-corrections it compares, the partial correction has the
#' smallest average absolute bias at 20, 100, and 500 tokens per vowel (0.116,
#' 0.031, and 0.029, against 0.173, 0.088, and 0.039 for full leave-one-out and
#' 0.185, 0.091, and 0.044 for none; \file{output/selfcorrection_d2.csv}, all
#' rows). There is no Monte-Carlo evidence at any other dimensionality, so the
#' settings at \code{d != 2} are computational choices, not calibrated ones.
#'
#' The bandwidth check of \code{rank_contrasts()} re-estimates
#' \eqn{\sqrt{JSD}} at half and twice the estimator's own bandwidth, selected
#' per category (\code{bracket_bw = "same"}), as the two-dimensional bandwidth
#' experiment did (\file{output/bandwidth_d2.csv}).
#'
#' @section The legacy settings:
#' \code{method = "legacy"} returns, unchanged, the settings phontrast 2.5.1
#' took from the JASA-era simulation study: the self-normalized estimator
#' evaluated at the pooled tokens of the pair, no leave-one-out correction, the
#' plug-in bandwidth with the \code{"ks"} engine at \code{d <= 4} and the
#' diagonal Scott bandwidth with \code{"fast_diag"} and 200 subsampled
#' evaluation points above, and a bandwidth check at half and twice one
#' diagonal Scott bandwidth selected on the pooled pair
#' (\code{bracket_bw = "scott.pooled"}). That estimator converges to a
#' different, lower quantity than the continuous JSD (see
#' \code{jsd_kde_nd()}), and the study's calibration is superseded; use these
#' settings only to reproduce results from phontrast 2.5.1 and earlier.
#'
#' @param d Positive integer; the number of acoustic features (dimensions).
#' @param method \code{"mc"} (default) or \code{"legacy"}.
#'
#' @return A list with elements \code{d}, \code{tier} (a label for the
#'   settings row applied), \code{calibrated} (\code{TRUE} only for
#'   \code{method = "mc"} at \code{d = 2}), \code{calibrated_at} (the
#'   dimensionalities the row was calibrated on: \code{2} for the Monte-Carlo
#'   row that holds \code{d = 2}, none for the other Monte-Carlo rows, and the
#'   JASA-era dimensionalities for the legacy rows), \code{method}, \code{bw},
#'   \code{engine}, \code{eval_on}, \code{eval_n}, \code{loo},
#'   \code{bracket_bw}, and \code{note}. The \code{method}, \code{bw},
#'   \code{engine}, \code{eval_on}, \code{eval_n}, and \code{loo} elements can
#'   be passed straight to \code{jsd_kde_nd()}, \code{estimate_jsd()}, or
#'   \code{phontrast()}. \code{bracket_bw} is read by \code{rank_contrasts()}
#'   only: \code{"same"} for the estimator's own bandwidth selected per
#'   category, \code{"scott.pooled"} for one diagonal Scott bandwidth selected
#'   on the pooled pair, or \code{"scott.diag"} for each category's own
#'   diagonal Scott bandwidth.
#'
#' @examples
#' recommended_estimator(2)
#' recommended_estimator(2, method = "legacy")$method
#' recommended_estimator(13)$engine
#'
#' set.seed(2026)
#' vowels <- data.frame(
#'   vowel = rep(c("ih", "eh"), each = 40),
#'   f1 = c(rnorm(40, 500, 55), rnorm(40, 565, 60)),
#'   f2 = c(rnorm(40, 1980, 150), rnorm(40, 1870, 155))
#' )
#' est <- recommended_estimator(2)
#' jsd_kde_nd(vowels, c("f1", "f2"), "vowel", method = est$method,
#'            bw = est$bw, engine = est$engine, loo = est$loo)
#' @export
recommended_estimator <- function(d, method = c("mc", "legacy")) {
  if (!is.numeric(d) || length(d) != 1L || !is.finite(d) || d < 1 || d != round(d)) {
    stop("`d` must be a single positive integer (the number of features).", call. = FALSE)
  }
  d <- as.integer(d)
  method <- match.arg(method)
  out <- if (identical(method, "mc")) .mc_estimator(d) else .legacy_estimator(d)
  c(list(d = d), out)
}

# Monte-Carlo settings. Calibrated at d = 2 only: the two-dimensional evidence
# (berrygrant/lab-agents @ 91182f09, projects/p-phontrast-methods/analysis/
# labphon_sim/README.md, "How sqrt(JSD) and OVL are estimated") used per-vowel
# ks::Hpi, method = "mc", and the partial leave-one-out correction; the
# self-correction comparison is output/selfcorrection_d2.csv (all rows).
.mc_estimator <- function(d) {
  if (d <= 4L) {
    list(
      tier = "d <= 4",
      calibrated = d == 2L,
      calibrated_at = 2L,
      method = "mc",
      bw = "Hpi",
      engine = "ks",
      eval_on = "pooled",
      eval_n = NULL,
      loo = TRUE,
      bracket_bw = "same",
      note = paste(
        "Monte-Carlo estimator, plug-in (Hpi) bandwidth per category, ks engine,",
        "every token evaluated, partial leave-one-out correction.",
        if (d == 2L) {
          "Calibrated: the settings of the two-dimensional evidence."
        } else {
          "Not calibrated: there is Monte-Carlo evidence at d = 2 only."
        }
      )
    )
  } else {
    list(
      tier = "d >= 5",
      calibrated = FALSE,
      calibrated_at = integer(0),
      method = "mc",
      bw = "scott.diag",
      engine = "fast_diag",
      eval_on = "pooled",
      eval_n = NULL,
      loo = TRUE,
      bracket_bw = "same",
      note = paste(
        "Monte-Carlo estimator, diagonal Scott bandwidth per category, fast_diag",
        "engine, every token evaluated, partial leave-one-out correction. Not",
        "calibrated: there is Monte-Carlo evidence at d = 2 only."
      )
    )
  }
}

# The settings phontrast 2.5.1 returned, unchanged, so that its results can be
# reproduced (JASA-era Table III; superseded).
.legacy_estimator <- function(d) {
  if (d <= 4L) {
    list(
      tier = "d <= 4",
      calibrated = FALSE,
      calibrated_at = c(2L, 4L),
      method = "legacy",
      bw = "Hpi",
      engine = "ks",
      eval_on = "pooled",
      eval_n = NULL,
      loo = FALSE,
      bracket_bw = "scott.pooled",
      note = paste(
        "Legacy (self-normalized) estimator, plug-in (Hpi) bandwidth, ks engine,",
        "densities evaluated at all pooled tokens, no leave-one-out correction.",
        "The settings of phontrast 2.5.1, kept to reproduce its results."
      )
    )
  } else if (d <= 13L) {
    list(
      tier = "5 <= d <= 13",
      calibrated = FALSE,
      calibrated_at = c(8L, 13L),
      method = "legacy",
      bw = "scott.diag",
      engine = "fast_diag",
      eval_on = "pooled",
      eval_n = 200L,
      loo = FALSE,
      bracket_bw = "scott.pooled",
      note = paste(
        "Legacy (self-normalized) estimator, diagonal Scott bandwidth, fast_diag",
        "engine, densities evaluated at 200 subsampled pooled tokens, no",
        "leave-one-out correction. The settings of phontrast 2.5.1, kept to",
        "reproduce its results."
      )
    )
  } else {
    list(
      tier = "d >= 14",
      calibrated = FALSE,
      calibrated_at = c(32L, 64L),
      method = "legacy",
      bw = "scott.diag",
      engine = "fast_diag",
      eval_on = "pooled",
      eval_n = 200L,
      loo = FALSE,
      bracket_bw = "scott.pooled",
      note = paste(
        "Legacy (self-normalized) estimator, diagonal Scott bandwidth, log-space",
        "fast_diag engine, 200 subsampled pooled tokens, no leave-one-out",
        "correction. The settings of phontrast 2.5.1, kept to reproduce its",
        "results."
      )
    )
  }
}
