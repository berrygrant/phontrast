# rank_contrasts(), protocol_floors(), and plot_rank_agreement() are deprecated
# in phontrast 2.6.0. Their deprecation warnings, and the message
# rank_contrasts() gives on the mc estimator about what it does not decide, are
# tested once, explicitly (test-rank-contrasts.R, test-ranking-plots.R); these
# wrappers silence them so that the other expectations read the results
# themselves. Any other warning still surfaces.
quiet_rank <- function(...) {
  suppressMessages(
    suppressWarnings(rank_contrasts(...), classes = "deprecatedWarning")
  )
}

# The 2.5.1 ranking: the legacy estimator and, with it, the 2.5.1 thresholds.
legacy_rank <- function(data, features, ...) {
  quiet_rank(
    data, features, ...,
    estimator = recommended_estimator(length(features), method = "legacy")
  )
}

quiet_floors <- function(...) {
  suppressWarnings(protocol_floors(...), classes = "deprecatedWarning")
}

quiet_agreement <- function(...) {
  suppressWarnings(plot_rank_agreement(...), classes = "deprecatedWarning")
}
