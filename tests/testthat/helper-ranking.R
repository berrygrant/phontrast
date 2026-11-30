# rank_contrasts() and protocol_floors() are deprecated in phontrast 2.6.0. The
# deprecation warning, and the message rank_contrasts() gives on the mc
# estimator about what it does not decide, are tested once, explicitly, in
# test-rank-contrasts.R; these wrappers silence those two so that the other
# expectations read the ranking itself. Any other warning still surfaces.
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
