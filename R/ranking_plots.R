#' Rank-agreement plot for a speaker ranking (deprecated)
#'
#' Draws a \code{rank_contrasts()} ranking: each speaker's Pillai percentile
#' rank against its Jensen-Shannon distance percentile rank, and the identity
#' line on which the two measures agree. Speakers at the \eqn{\sqrt{JSD}}
#' ceiling have no rank and are listed in the caption instead of drawn.
#' Like \code{rank_contrasts()}, it is deprecated and will be removed with it;
#' calling it warns. \code{plot()} and \code{ggplot2::autoplot()} on a ranking
#' draw the same plot without a further warning, since
#' \code{rank_contrasts()} has already warned.
#'
#' On the Monte-Carlo estimator no inspection band is drawn and no speaker is
#' flagged or set aside, because no margin is calibrated on it (see
#' \code{rank_contrasts()}). For a ranking computed with the legacy estimator
#' (phontrast 2.5.1) the plot is as in 2.5.1: the band of \code{margin} either
#' side of the identity line, flagged speakers outside it, set-aside speakers
#' crossed, and speakers whose flag may not be read hollow.
#'
#' @param ranking A \code{phontrast_ranking} object from
#'   \code{rank_contrasts()}.
#' @param label Which speakers to name on the plot: \code{"flagged"}
#'   (default: flagged or set-aside speakers; none on the Monte-Carlo
#'   estimator), \code{"all"}, or \code{"none"}.
#' @param base_size Base font size passed to \code{theme_phontrast()}.
#'
#' @return A \pkg{ggplot2} plot object.
#'
#' @seealso \code{rank_contrasts()}, \code{inspect_contrast()}.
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
#' ranking <- suppressWarnings(
#'   rank_contrasts(cohort, c("f1", "f2"), "vowel", "speaker", bw_check = FALSE)
#' )
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   suppressWarnings(plot_rank_agreement(ranking, label = "all"))
#' }
#' @export
plot_rank_agreement <- function(ranking,
                                label = c("flagged", "all", "none"),
                                base_size = 12) {
  .Deprecated(
    msg = paste(
      "plot_rank_agreement() is deprecated, together with rank_contrasts(), and",
      "will be removed in a future release."
    )
  )
  .plot_rank_agreement(ranking, label = label, base_size = base_size)
}

# The rank-agreement plot itself, shared by plot_rank_agreement() and the
# plot() / autoplot() methods (which do not warn again).
.plot_rank_agreement <- function(ranking,
                                 label = c("flagged", "all", "none"),
                                 base_size = 12) {
  .require_ggplot2()
  label <- match.arg(label)
  .check_ranking(ranking)
  pa <- attr(ranking, "protocol")
  margin <- pa$margin

  df <- as.data.frame(ranking)
  df$status <- .ranking_status(df, legacy = identical(pa$estimator$method, "legacy"))
  drawn <- df[!is.na(df$pr_jsd) & !is.na(df$pr_pillai), , drop = FALSE]

  p <- ggplot2::ggplot()
  # The inspection band only where a margin applies (the legacy estimator).
  if (is.numeric(margin) && length(margin) == 1L && is.finite(margin)) {
    band <- data.frame(x = c(0, 1), lo = c(0, 1) - margin, hi = c(0, 1) + margin)
    p <- p + ggplot2::geom_ribbon(
      data = band,
      ggplot2::aes(x = .data[["x"]], ymin = .data[["lo"]], ymax = .data[["hi"]]),
      fill = "grey88", alpha = 0.7
    )
  }
  p <- p +
    ggplot2::geom_abline(
      slope = 1, intercept = 0, linetype = "dashed",
      colour = .phontrast_ink_muted, linewidth = 0.45
    )

  if (nrow(drawn)) {
    p <- p + ggplot2::geom_point(
      data = drawn,
      ggplot2::aes(
        x = .data[["pr_pillai"]], y = .data[["pr_jsd"]],
        colour = .data[["status"]], shape = .data[["status"]]
      ),
      size = 2.7, stroke = 0.9
    )
    to_label <- switch(
      label,
      none = drawn[0, , drop = FALSE],
      all = drawn,
      flagged = drawn[drawn$status %in% c("flagged", "set aside"), , drop = FALSE]
    )
    if (nrow(to_label)) {
      p <- p + ggplot2::geom_text(
        data = to_label,
        ggplot2::aes(
          x = .data[["pr_pillai"]], y = .data[["pr_jsd"]],
          label = .data[["group"]]
        ),
        nudge_y = 0.035, vjust = 0, size = 3, colour = .phontrast_ink,
        show.legend = FALSE
      )
    }
  }

  p <- p +
    ggplot2::scale_colour_manual(values = .ranking_status_colours(), drop = FALSE) +
    ggplot2::scale_shape_manual(values = .ranking_status_shapes(), drop = FALSE) +
    ggplot2::coord_equal(xlim = c(0, 1), ylim = c(0, 1)) +
    ggplot2::labs(
      x = "Pillai percentile rank",
      y = expression(sqrt(JSD) ~ "percentile rank"),
      colour = "status", shape = "status",
      caption = .ranking_caption(df, pa)
    ) +
    theme_phontrast(base_size = base_size)
  p
}

#' Plot a rank_contrasts() result directly
#'
#' \code{rank_contrasts()} results carry the class \code{"phontrast_ranking"},
#' so \code{plot(ranking)} draws the rank-agreement plot of
#' \code{plot_rank_agreement()} and \code{ggplot2::autoplot(ranking)} returns
#' it unprinted. Neither warns: the ranking came from \code{rank_contrasts()},
#' which already did. Both go when \code{rank_contrasts()} is removed.
#'
#' @param x,object A \code{phontrast_ranking} object.
#' @param ... Passed on to \code{plot_rank_agreement()} (\code{label},
#'   \code{base_size}).
#'
#' @return \code{plot()} draws the plot and returns it invisibly;
#'   \code{autoplot()} returns the \pkg{ggplot2} object unprinted.
#' @export
plot.phontrast_ranking <- function(x, ...) {
  p <- .plot_rank_agreement(x, ...)
  print(p)
  invisible(p)
}

#' @rdname plot.phontrast_ranking
#' @exportS3Method ggplot2::autoplot
autoplot.phontrast_ranking <- function(object, ...) {
  .plot_rank_agreement(object, ...)
}

#' Inspect one contrast across bandwidths
#'
#' Redraws one speaker's contrast (or any one two-category contrast) with
#' \code{plot_contrast()}'s distribution-aware layers, one panel per kernel
#' bandwidth, at half, at the selected, and at twice the bandwidth by default.
#' Each panel is labelled with the Jensen-Shannon distance and shared mass at
#' that bandwidth, computed with the estimator's method, and with the Pillai
#' trace, which takes no bandwidth.
#'
#' \code{inspect_contrast()} takes either a data frame of tokens, the
#' replacement workflow for the deprecated \code{rank_contrasts()}, or a
#' \code{rank_contrasts()} ranking.
#'
#' \describe{
#'   \item{A data frame}{Name the \code{features} to display (one or two),
#'     the \code{category_col}, and, to pick one speaker out of several,
#'     \code{group_col} and \code{group}. The metrics are computed on
#'     \code{metric_features} (default: the displayed features) with
#'     \code{estimator} (default:
#'     \code{recommended_estimator(length(metric_features))}, the Monte-Carlo
#'     settings), and the panels scale the estimator's bracket bandwidth
#'     (\code{estimator$bracket_bw}; by default each category's own plug-in
#'     bandwidth, so the x1 panel repeats the reported estimate).}
#'   \item{A ranking}{The tokens, features, and estimator come from the
#'     ranking itself (\code{attr(ranking, "protocol")}), so no further data
#'     is needed; \code{group} names the speaker. The panels scale the
#'     ranking's bracket bandwidth, so the x0.5 and x2 panels repeat its
#'     \code{sqrt_jsd_half} and \code{sqrt_jsd_double}, and the subtitle
#'     restates the reported ranks and the bandwidth check.}
#' }
#'
#' @param ranking A data frame of tokens, or a \code{phontrast_ranking} object
#'   from \code{rank_contrasts()}.
#' @param group For a ranking, the speaker (a value of \code{ranking$group}) to
#'   inspect. For a data frame with \code{group_col}, the group to inspect (as
#'   \code{phontrast()} labels it); omit it without \code{group_col}.
#' @param features Features to display, one or two. For a ranking, by default
#'   the ranking's own features, which must then number one or two; for a
#'   ranking in more than two dimensions name two of its features here (the
#'   annotated metrics are still computed on all of them). For a data frame,
#'   required.
#' @param bw_scales Positive bandwidth multipliers, one panel each (default
#'   \code{c(0.5, 1, 2)}).
#' @param levels,points,overlap,grid_n,point_alpha,point_size,reverse_x,reverse_y
#'   As in \code{plot_contrast()}.
#' @param category_col Data frame only: string; the column with the two
#'   categories.
#' @param group_col Data frame only: optional character vector of grouping
#'   columns (for example the speaker column).
#' @param metric_features Data frame only: the features the annotated metrics
#'   are computed on (default: \code{features}); must include the displayed
#'   features.
#' @param estimator Data frame only: kernel estimator settings as returned by
#'   \code{recommended_estimator()} (default:
#'   \code{recommended_estimator(length(metric_features))}).
#' @param eval_seed Data frame only: optional integer seed for an evaluation
#'   subsample (\code{estimator$eval_n}).
#'
#' @return A \pkg{ggplot2} plot object. The per-panel metrics are attached as
#'   \code{attr(p, "inspect_metrics")}.
#'
#' @seealso \code{phontrast()}, \code{plot_contrast()},
#'   \code{percentile_rank()}, \code{rank_contrasts()}.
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
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   inspect_contrast(cohort, "s04", features = c("f1", "f2"),
#'                    category_col = "vowel", group_col = "speaker")
#' }
#' @export
inspect_contrast <- function(ranking,
                             group = NULL,
                             features = NULL,
                             bw_scales = c(0.5, 1, 2),
                             levels = c(0.5, 0.8, 0.95),
                             points = TRUE,
                             overlap = TRUE,
                             grid_n = NULL,
                             point_alpha = 0.55,
                             point_size = 1.6,
                             reverse_x = FALSE,
                             reverse_y = FALSE,
                             category_col = NULL,
                             group_col = NULL,
                             metric_features = NULL,
                             estimator = NULL,
                             eval_seed = NULL) {
  .require_ggplot2()
  src <- if (inherits(ranking, "phontrast_ranking")) {
    if (!is.null(category_col) || !is.null(group_col) || !is.null(metric_features) ||
        !is.null(estimator) || !is.null(eval_seed)) {
      stop(
        "`category_col`, `group_col`, `metric_features`, `estimator`, and ",
        "`eval_seed` apply to a data frame only; a ranking carries its own.",
        call. = FALSE
      )
    }
    .inspect_source_ranking(ranking, group, features)
  } else if (is.data.frame(ranking)) {
    .inspect_source_data(
      ranking, group, features, category_col, group_col, metric_features,
      estimator, eval_seed
    )
  } else {
    stop(
      "`ranking` must be a data frame of tokens or the result of rank_contrasts().",
      call. = FALSE
    )
  }
  if (!is.numeric(bw_scales) || !length(bw_scales) || any(!is.finite(bw_scales)) ||
      any(bw_scales <= 0) || anyDuplicated(bw_scales)) {
    stop("`bw_scales` must be distinct positive finite numbers.", call. = FALSE)
  }
  .check_bool(points, "points")
  .check_bool(overlap, "overlap")
  .check_bool(reverse_x, "reverse_x")
  .check_bool(reverse_y, "reverse_y")
  .check_plot_number(point_alpha, "point_alpha", lower = 0, upper = 1)
  .check_plot_number(point_size, "point_size", lower = 0)
  .check_contrast_levels(levels)
  features <- src$display
  d <- length(features)
  grid_n <- .check_contrast_grid_n(grid_n, d)

  df_g <- src$df_g
  category_col <- src$category_col
  levs <- .two_levels(df_g[[category_col]], "category_col")
  est <- src$est
  br <- .bracket_bandwidth(est)

  # ---- one panel per bandwidth, drawn and scored at that bandwidth ----
  layer <- list(curves = list(), regions = list(), ov = list(), tokens = list())
  metrics <- vector("list", length(bw_scales))
  for (i in seq_along(bw_scales)) {
    s <- bw_scales[i]
    panel <- sprintf("bandwidth x%s", format(s))
    comp <- .contrast_panel_data(
      df_g = df_g, features = features, category_col = category_col,
      levs = levs, density = "kde", bw = br$bw, levels = levels,
      grid_n = grid_n, label = panel, bw_scale = s, pool_bw = br$pool_bw
    )
    layer$curves[[panel]] <- comp$curves
    layer$regions[[panel]] <- comp$regions
    layer$ov[[panel]] <- comp$ov
    layer$tokens[[panel]] <- comp$tokens
    metrics[[i]] <- .inspect_panel_metrics(
      df_g = df_g, features = src$metric_features, category_col = category_col,
      est = est, bw = br$bw, bw_scale = s, pool_bw = br$pool_bw,
      eval_seed = src$eval_seed, panel = panel
    )
  }
  metrics <- do.call(rbind, metrics)
  metrics$pillai <- src$pillai
  rownames(metrics) <- NULL

  curves <- do.call(rbind, layer$curves)
  regions <- do.call(rbind, layer$regions)
  ov <- do.call(rbind, layer$ov)
  tokens <- do.call(rbind, layer$tokens)
  rownames(ov) <- rownames(tokens) <- NULL
  if (!is.null(curves)) rownames(curves) <- NULL
  if (!is.null(regions)) rownames(regions) <- NULL
  if (d == 2L && !is.null(ov) && nrow(ov)) {
    ov_max <- max(ov$ov, na.rm = TRUE)
    if (is.finite(ov_max) && ov_max > 0) ov$ov <- ov$ov / ov_max
    ov <- ov[ov$ov > 0.004, , drop = FALSE]
  }

  p <- if (d == 1L) {
    .build_contrast_1d(
      curves = curves, ov = ov, tokens = tokens, feature = features[[1]],
      category_col = category_col, points = points, overlap = overlap,
      point_alpha = point_alpha
    )
  } else {
    .build_contrast_2d(
      regions = regions, ov = ov, tokens = tokens, features = features,
      category_col = category_col, points = points, overlap = overlap,
      point_alpha = point_alpha, point_size = point_size
    )
  }

  fmt <- function(x) ifelse(is.finite(x), sprintf("%.2f", x), "NA")
  lab_df <- data.frame(
    .group = metrics$panel,
    .lab = paste0(
      "sqrt(JSD) ", fmt(metrics$sqrt_jsd), "\n",
      "shared mass ", fmt(metrics$shared_mass), "\n",
      "Pillai ", fmt(metrics$pillai)
    ),
    stringsAsFactors = FALSE
  )
  lab_df$.x <- if (isTRUE(reverse_x)) Inf else -Inf
  lab_df$.y <- if (isTRUE(reverse_y) && d == 2L) -Inf else Inf
  p <- p + .annotation_label_layer(
    lab_df,
    ggplot2::aes(x = .data[[".x"]], y = .data[[".y"]], label = .data[[".lab"]])
  )

  if (isTRUE(reverse_x)) p <- p + ggplot2::scale_x_reverse()
  if (isTRUE(reverse_y) && d == 2L) p <- p + ggplot2::scale_y_reverse()
  p <- p + ggplot2::facet_wrap(ggplot2::vars(.data[[".group"]]))

  counts <- table(factor(df_g[[category_col]], levels = levs))
  n_metric <- length(src$metric_features)
  p <- p + ggplot2::labs(
    title = src$title,
    subtitle = src$subtitle,
    caption = paste0(
      "density: kde (", est$method, " estimator; bw = ",
      if (isTRUE(br$pool_bw)) "pooled " else "", br$bw, " x",
      paste(vapply(bw_scales, format, character(1)), collapse = "/"), ")",
      if (d == 2L) paste0("; regions: ", paste0(round(100 * levels), "%", collapse = "/"),
                          " highest-density") else "",
      "; n: ", paste(levs, as.integer(counts), collapse = ", "),
      "; metrics on ", n_metric, " feature", if (n_metric == 1L) "" else "s",
      " (", paste(src$metric_features, collapse = ", "), ")"
    )
  )
  p <- .phontrast_style(p, fill = (d == 1L))
  attr(p, "inspect_metrics") <- metrics
  p
}

# What inspect_contrast() draws, from a rank_contrasts() ranking.
.inspect_source_ranking <- function(ranking, group, features) {
  .check_ranking(ranking)
  pa <- attr(ranking, "protocol")
  if (!is.character(group) || length(group) != 1L || !group %in% ranking$group) {
    stop(
      "`group` must be one of the ranked groups: ",
      paste(utils::head(ranking$group, 10L), collapse = ", "),
      if (nrow(ranking) > 10L) ", ..." else "", ".",
      call. = FALSE
    )
  }
  if (is.null(features)) {
    features <- pa$features
  }
  if (!is.character(features) || !length(features) || length(features) > 2L ||
      !all(features %in% pa$features)) {
    stop(
      "`features` must name one or two of the ranking's features (",
      paste(pa$features, collapse = ", "), ") to display.",
      call. = FALSE
    )
  }
  row <- as.data.frame(ranking)[ranking$group == group, , drop = FALSE]
  list(
    df_g = .split_groups(pa$data, pa$group_col)[[group]],
    display = features,
    metric_features = pa$features,
    category_col = pa$category_col,
    est = .check_estimator_spec(pa$estimator),
    eval_seed = pa$eval_seed,
    pillai = row$pillai,
    title = group,
    subtitle = .inspect_subtitle(row, pa)
  )
}

# What inspect_contrast() draws, from a data frame of tokens.
.inspect_source_data <- function(data, group, features, category_col, group_col,
                                 metric_features, estimator, eval_seed) {
  if (is.null(features)) {
    stop("`features` must name the one or two features to display.", call. = FALSE)
  }
  if (is.null(metric_features)) {
    metric_features <- features
  }
  if (!is.character(category_col) || length(category_col) != 1L) {
    stop("`category_col` must name the column with the two categories.", call. = FALSE)
  }
  .validate_metric_inputs(data, metric_features, category_col, group_col)
  group_col <- .check_group_cols(group_col)
  if (!is.character(features) || !length(features) || length(features) > 2L ||
      !all(features %in% metric_features)) {
    stop(
      "`features` must name one or two of the metric features (",
      paste(metric_features, collapse = ", "), ") to display.",
      call. = FALSE
    )
  }
  if (is.null(estimator)) {
    estimator <- recommended_estimator(length(metric_features))
  }
  est <- .check_estimator_spec(estimator)
  df <- .metric_data(data, c(group_col, category_col, metric_features))
  .check_numeric_features(df, metric_features)
  if (is.null(group_col)) {
    if (!is.null(group)) {
      stop("`group` needs `group_col`, the column(s) it is a value of.", call. = FALSE)
    }
    df_g <- df
    title <- NULL
  } else {
    groups <- .split_groups(df, group_col)
    if (!is.character(group) || length(group) != 1L || !group %in% names(groups)) {
      stop(
        "`group` must be one of the groups of `group_col`: ",
        paste(utils::head(names(groups), 10L), collapse = ", "),
        if (length(groups) > 10L) ", ..." else "", ".",
        call. = FALSE
      )
    }
    df_g <- groups[[group]]
    title <- group
  }
  counts <- .observed_category_counts(df_g[[category_col]])
  if (length(counts) != 2L) {
    stop("The contrast must have exactly two observed categories.", call. = FALSE)
  }
  main <- .protocol_kernel(
    df_g = df_g, features = metric_features, category_col = category_col,
    est = est, bw = est$bw, bw_scale = 1, eval_seed = eval_seed,
    with_overlap = TRUE, metric = "inspect_contrast()"
  )
  pillai <- tryCatch(
    pillai_overlap(df_g, metric_features, category_col)$pillai,
    error = function(e) NA_real_
  )
  fmt <- function(x) ifelse(is.finite(x), sprintf("%.2f", x), "NA")
  list(
    df_g = df_g,
    display = features,
    metric_features = metric_features,
    category_col = category_col,
    est = est,
    eval_seed = eval_seed,
    pillai = pillai,
    title = title,
    subtitle = sprintf(
      "reported sqrt(JSD) %s (%s, bw = %s x1), Pillai %s, shared mass %s",
      fmt(main$sqrt_jsd), est$method, est$bw, fmt(pillai), fmt(main$shared_mass)
    )
  )
}

# ---- helpers -----------------------------------------------------------------

.check_ranking <- function(ranking) {
  if (!inherits(ranking, "phontrast_ranking") || is.null(attr(ranking, "protocol")) ||
      !all(.ranking_required_cols() %in% names(ranking))) {
    stop(
      "`ranking` must be the unmodified result of rank_contrasts() (a column ",
      "subset no longer carries the protocol columns).",
      call. = FALSE
    )
  }
  invisible(ranking)
}

.ranking_status_levels <- c("agrees", "flagged", "set aside", "flag not readable",
                            "no flag (mc)")

# On the Monte-Carlo estimator no flag is calibrated, so every ranked speaker
# is "no flag (mc)"; the legacy statuses are those of phontrast 2.5.1.
.ranking_status <- function(df, legacy = TRUE) {
  if (!legacy) {
    return(factor(rep("no flag (mc)", nrow(df)), levels = "no flag (mc)"))
  }
  status <- rep("agrees", nrow(df))
  status[is.na(df$flag)] <- "flag not readable"
  status[df$flag %in% TRUE] <- "flagged"
  if ("set_aside" %in% names(df)) {
    status[df$set_aside %in% TRUE] <- "set aside"
  }
  factor(status, levels = .ranking_status_levels[1:4])
}

.ranking_status_colours <- function() {
  stats::setNames(
    unname(.phontrast_colors[c("blue", "vermillion", "orange", "grey", "blue")]),
    .ranking_status_levels
  )
}

.ranking_status_shapes <- function() {
  stats::setNames(c(16, 16, 4, 1, 16), .ranking_status_levels)
}

.ranking_caption <- function(df, pa) {
  fmt_floor <- function(f) if (is.finite(f)) format(f) else "none"
  legacy <- identical(pa$estimator$method, "legacy")
  at_ceiling <- df$group[df$at_ceiling %in% TRUE]
  parts <- c(
    sprintf("k = %d ranked", pa$k),
    if (length(at_ceiling)) {
      sprintf("at ceiling (sqrt(JSD) >= %s, not drawn): %s", format(pa$ceiling),
              paste(at_ceiling, collapse = ", "))
    },
    if (legacy) sprintf("margin %s", format(pa$margin)) else "no flag (margin not calibrated on mc)",
    if (legacy) {
      sprintf("d = %d: rank floor %s, flag floor %s tokens per category", pa$d,
              fmt_floor(pa$floors$rank_floor), fmt_floor(pa$floors$flag_floor))
    } else {
      sprintf("d = %d: rank floor %s tokens per category", pa$d,
              fmt_floor(pa$floors$rank_floor))
    },
    sprintf("kernel %s %s/%s", pa$estimator$method,
            pa$estimator$bw, pa$estimator$engine),
    if (!isTRUE(pa$bw_check)) {
      "bandwidth check not run"
    } else if (legacy) {
      sprintf("bandwidth check x0.5/x2: %d set aside", sum(df$set_aside %in% TRUE))
    } else {
      "bandwidth check x0.5/x2 reported, nothing set aside"
    }
  )
  paste(parts, collapse = "; ")
}

.inspect_panel_metrics <- function(df_g, features, category_col, est, bw,
                                   bw_scale, pool_bw, eval_seed, panel) {
  m <- .protocol_kernel(
    df_g = df_g, features = features, category_col = category_col, est = est,
    bw = bw, bw_scale = bw_scale, pool_bw = pool_bw,
    eval_seed = eval_seed, with_overlap = TRUE, metric = "inspect_contrast()"
  )
  data.frame(
    panel = panel,
    bw_scale = bw_scale,
    sqrt_jsd = m$sqrt_jsd,
    shared_mass = m$shared_mass,
    stringsAsFactors = FALSE
  )
}

.inspect_subtitle <- function(row, pa) {
  fmt <- function(x) ifelse(is.finite(x), sprintf("%.2f", x), "NA")
  legacy <- identical(pa$estimator$method, "legacy")
  if (isTRUE(row$at_ceiling)) {
    first <- sprintf(
      "reported sqrt(JSD) %s: at ceiling, excluded from rank comparisons; Pillai %s; shared mass %s",
      fmt(row$sqrt_jsd), fmt(row$pillai), fmt(row$shared_mass)
    )
  } else {
    verdict <- if (!legacy) {
      "no flag on mc"
    } else if (is.na(row$flag)) {
      "flag not readable"
    } else if (isTRUE(row$flag)) {
      "flagged"
    } else {
      "agrees"
    }
    first <- sprintf(
      "reported sqrt(JSD) %s (rank %s), Pillai %s (rank %s): rank_diff %+.2f, %s",
      fmt(row$sqrt_jsd), fmt(row$pr_jsd), fmt(row$pillai), fmt(row$pr_pillai),
      row$rank_diff, verdict
    )
  }
  if (!isTRUE(pa$bw_check) || !"bw_shift" %in% names(row)) {
    return(first)
  }
  second <- if (is.na(row$bw_shift)) {
    "bandwidth check: no rank to shift"
  } else {
    sprintf(
      "bandwidth check: rank shift %+.2f%s, %s",
      row$bw_shift,
      if (isTRUE(row$sign_change)) ", rank difference changes sign" else "",
      if (!legacy) "nothing set aside on mc" else if (isTRUE(row$set_aside)) "set aside" else "not set aside"
    )
  }
  paste0(first, "\n", second)
}
