# Round 5: real server logic, browser input types and displayed values.
skip_on_cran()

suppressPackageStartupMessages({
  library(shiny)
  library(dplyr)
  library(purrr)
  library(tibble)
  library(ggplot2)
  library(olsrr)
  library(blorr)
})

fx5_run <- function(app, files, d, code, initial = list()) {
  context <- as.list(parent.frame())
  old <- setwd(xpl_app_dir(app))
  on.exit(setwd(old), add = TRUE)
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  srv <- function(input, output, session) {
    reserved <- c(names(formals(fx5_run)), "context", "old", "srv", "expr", "input", "output", "session")
    list2env(context[setdiff(names(context), reserved)], environment())
    final_split <- reactiveValues(train = d, test = NULL)
    data <- reactive(d)
    if (length(initial)) do.call(session$setInputs, initial)
    for (logic_file in files) source(file.path("logic", logic_file), local = TRUE)
    drawn <- new.env(parent = emptyenv())
    plots <- new.env(parent = emptyenv())
    wrap_curve <- function(fn) {
      force(fn)
      function(...) {
        value <- fn(...)
        plots[[shiny::getCurrentOutputInfo()$name]] <- value
        value
      }
    }
    for (nm in c("blr_roc_curve", "blr_ks_chart")) assign(nm, wrap_curve(get(nm)))
    if (exists("hist_plot", mode = "function")) {
      hist_plot <- local({
        fn <- hist_plot
        function(...) {
          args <- list(...)
          result <- do.call(fn, args)
          drawn[[shiny::getCurrentOutputInfo()$name]] <- args
          result
        }
      })
    }
  }
  expr <- substitute(code)
  eval(substitute(shiny::testServer(srv, EXPR), list(EXPR = expr)))
}

fx5_values <- function(p) ggplot2::ggplot_build(p)$data
fx5_text <- function(x) gsub("\\s+", " ", paste(x, collapse = "\n"))

test_that("X1: every histogram output scales to its own drawn bars", {
  .GlobalEnv$.fx5_hist_drawn <- new.env(parent = emptyenv())
  trace("hist.default", where = asNamespace("graphics"), print = FALSE,
    exit = quote({
      info <- shiny::getCurrentOutputInfo()
      if (plot && !is.null(info)) .GlobalEnv$.fx5_hist_drawn[[info$name]] <- list(hist = r, ylim = ylim)
    }))
  on.exit(untrace("hist.default", where = asNamespace("graphics")), add = TRUE)
  on.exit(rm(list = ".fx5_hist_drawn", envir = .GlobalEnv), add = TRUE)
  fx5_run("visualize", "logic_hist.R", mtcars, {
    session$setInputs(hist_select = "mpg", nbins = 5, bin_intervals = 3,
      `n_bin_int 1` = 10.4, `n_bin_int 2` = 18.3, `n_bin_int 3` = 26.2, `n_bin_int 4` = 34,
      hist_title = "", hist_xlabel = "", hist_ylabel = "", hist_hideaxes = "TRUE",
      hist_showlabels = "FALSE", ncolhist = 1, `n_col_hist 1` = "blue",
      nborhist = 1, `n_bor_hist 1` = "black", hist_leg_yn = "TRUE",
      hist_leg_names = 1, `n_nameshist_ 1` = "MPG", hist_leg_point = 1, `n_pointhist_ 1` = 15,
      hist_leg_x = 25, hist_leg_y = 1, hist_leg_boxtype = "o", hist_leg_boxcol = "white",
      hist_leg_boxlty = 1, hist_leg_boxlwd = 1, hist_leg_boxborcol = "black",
      hist_leg_boxxjust = 0, hist_leg_boxyjust = 1, hist_leg_textcol = "black",
      hist_leg_textfont = 1, hist_leg_textcolumns = 1, hist_leg_texthoriz = "FALSE",
      hist_leg_title = "", hist_leg_titlecol = "black", hist_leg_textadj = .5,
      hist_coltitle = "black", hist_colsub = "black", hist_colaxis = "black", hist_collabel = "black",
      hist_fontmain = 1, hist_fontsub = 1, hist_fontaxis = 1, hist_fontlab = 1,
      hist_cexmain = 1, hist_cexsub = 1, hist_cexaxis = 1, hist_cexlab = 1)
    # The app creates controls for all chart families. Supply their real
    # defaults too, so the old histogram's copied box IDs do not mask X1.
    session$setInputs(bbox_plottext = "", bbox_text_x_loc = 0, bbox_text_y_loc = 0,
      bbox_textcolor = "black", bbox_textfont = 1, bbox_textsize = 1,
      bbox_mtextplot = "", bbox_mtext_side = 3, bbox_mtext_line = .5,
      bbox_mtextadj = .5, bbox_mtextcolor = "black", bbox_mtextfont = 1, bbox_mtextsize = 1,
      hist_plottext = "Histogram annotation", hist_text_x_loc = 20, hist_text_y_loc = .02,
      hist_textcolor = "black", hist_textfont = 1, hist_textsize = 1,
      hist_mtextplot = "", hist_mtext_side = 3, hist_mtext_line = .5,
      hist_mtextadj = .5, hist_mtextcolor = "black", hist_mtextfont = 1, hist_mtextsize = 1)
    for (opt in c("Bins", "Intervals", "None", "Sturges", "Scott", "FD")) {
      session$setInputs(bin_opt = if (opt %in% c("Bins", "Intervals")) opt else "Algorithms",
        alg_options = if (opt %in% c("Bins", "Intervals")) "None" else opt)
      for (right in c("TRUE", "FALSE")) for (prob in c("TRUE", "FALSE")) {
        session$setInputs(hist_interval = right, hist_frequency = prob)
        for (id in c(paste0("hist_", 1:6), "hist_final")) {
          output[[id]]
          got <- .GlobalEnv$.fx5_hist_drawn[[id]]
          breaks <- if (id == "hist_1" || opt %in% c("Bins", "None")) h()$bins else
            if (opt == "Intervals") c(10.4, 18.3, 26.2, 34) else opt
          ref <- graphics::hist(mtcars$mpg, breaks = breaks, right = as.logical(right), plot = FALSE)
          expect_equal(got$hist$breaks, ref$breaks, info = paste(id, opt, right, prob))
          expect_equal(got$hist$counts, ref$counts)
          expect_equal(got$hist$density, ref$density)
          expect_equal(got$ylim, c(0, 1.05 * max(if (as.logical(prob)) ref$density else ref$counts)),
            info = paste(id, opt, right, prob))
          if (id %in% c("hist_5", "hist_6", "hist_final")) {
            expect_identical(drawn[[id]]$text_p, "Histogram annotation")
            expect_equal(drawn[[id]]$text_x_loc, 20)
          }
        }
      }
    }
  })
})

for (f in c("y ~ log(age) + duration", "y ~ age + factor(housing)")) {
  for (prev in c(FALSE, TRUE)) for (test in c(FALSE, TRUE)) {
    test_that(paste("X2: six logistic validation tabs", f, "previous", prev, "test", test), {
      d <- blorr::bank_marketing
      train <- d[1:3200, ]
      heldout <- d[3201:nrow(d), ]
      fx5_run("blorr", c("logic_regress.R", "logic_validation.R"), train, {
        final_split$test <- heldout
        session$setInputs(regress_fmla = f, submit_regress = 1)
        ref <- glm(as.formula(f), train, family = binomial())
        expect_equal(coef(model()), coef(ref))
        # Force a data edit after the previous fit was actually computed.
        # Training validation must still predict the original retained rows.
        if (prev) final_split$train <- train[1:1600, ]
        checked <- if (test) heldout else train
        for (prefix in c("conf", "hoslem", "lift", "roc", "ks", "lorenz")) {
          args <- setNames(list(prev, test, f, 1), paste0(prefix,
            c("_use_prev", "_use_test_data", "_fmla", "")))
          args[[prefix]] <- NULL
          args[[paste0("submit_", prefix)]] <- 1
          args$conf_cutoff <- .5
          do.call(session$setInputs, args)
        }
        cm <- blorr::blr_confusion_matrix(ref, data = checked)
        hl <- blorr::blr_test_hosmer_lemeshow(ref, data = checked)
        gains <- blorr::blr_gains_table(ref, data = checked)
        expect_equal(conf_result(), cm)
        expect_equal(hoslem_result(), hl)
        expect_equal(lift_result(), gains)
        expect_equal(roc_result(), gains)
        expect_equal(ks_result(), gains)
        expect_equal(fx5_text(output$conf_out), fx5_text(capture.output(print(cm))))
        expect_equal(fx5_text(output$hoslem_out), fx5_text(capture.output(print(hl))))
        expect_equal(fx5_text(output$gains_table_out), fx5_text(capture.output(print(gains))))
        lp <- blorr::blr_lorenz_curve(ref, data = checked, print_plot = FALSE)
        expect_equal(fx5_values(lorenz_result()), fx5_values(lp))
        expect_equal(lorenz_result()$labels$subtitle, lp$labels$subtitle)
        for (id in c("lift_out", "roc_out", "ks_out", "lorenz_out")) expect_type(output[[id]], "list")
        expect_equal(fx5_values(plots$roc_out), fx5_values(blorr::blr_roc_curve(gains, print_plot = FALSE)))
        expect_equal(fx5_values(plots$ks_out), fx5_values(blorr::blr_ks_chart(gains, print_plot = FALSE)))
        # New Submit must use current data, even with identical formula text.
        if (prev) {
          session$setInputs(submit_regress = 2)
          expect_equal(coef(model()), coef(glm(as.formula(f), train[1:1600, ], family = binomial())))
          if (!test) {
            session$setInputs(submit_conf = 2)
            expect_equal(sum(conf_result()$conf_matrix), 1600)
          }
        }
      })
    })
  }
}

test_that("X3: residual vs regressor uses retained rows after data edits", {
  d <- mtcars
  d$hp[c(2, 7)] <- NA_real_
  fx5_run("olsrr", c("logic_regress.R", "logic_regdiag.R"), d, {
    session$setInputs(regress_fmla = "mpg ~ log(disp) + hp", submit_regress = 1)
    ref <- lm(mpg ~ log(disp) + hp, d)
    expect_equal(coef(model()), coef(ref))
    used <- d[match(rownames(model.frame(ref)), rownames(d)), ]
    expected <- fx5_values(olsrr::rvsr_plot_shiny(ref, used, "wt"))
    for (changed in list(d[1:15, ], iris)) {
      final_split$train <- changed
      session$setInputs(resreg_use_prev = TRUE, resreg_var = "wt",
        submit_resreg_plot = (input$submit_resreg_plot %||% 0) + 1)
      expect_equal(fx5_values(d_resreg_mod()), expected)
      expect_equal(nrow(fx5_values(d_resreg_mod())[[1]]), 30L)
      expect_type(output$rvsrplot, "list")
    }
    session$setInputs(resreg_var = "Sepal.Length", submit_resreg_plot = 3)
    err <- tryCatch(output$rvsrplot, error = identity)
    expect_s3_class(err, "shiny.silent.error")
    expect_identical(conditionMessage(err), "Select a regressor from the model's retained training data.")
    final_split$train <- d[1:15, ]
    session$setInputs(submit_regress = 2, resreg_var = "wt", submit_resreg_plot = 4)
    ref <- lm(mpg ~ log(disp) + hp, d[1:15, ])
    used <- d[match(rownames(model.frame(ref)), rownames(d)), ]
    expect_equal(fx5_values(d_resreg_mod()), fx5_values(olsrr::rvsr_plot_shiny(ref, used, "wt")))
  })
})

test_that("Fresh F2: zero custom bar widths use the default width and correct counts", {
  .GlobalEnv$.fx5_bars <- new.env(parent = emptyenv())
  trace("barplot.default", where = asNamespace("graphics"), print = FALSE,
    tracer = quote({
      info <- shiny::getCurrentOutputInfo()
      if (!is.null(info)) .GlobalEnv$.fx5_bars[[info$name]] <- list(height = height, width = width)
    }))
  on.exit(untrace("barplot.default", where = asNamespace("graphics")), add = TRUE)
  on.exit(rm(list = ".fx5_bars", envir = .GlobalEnv), add = TRUE)
  d <- descriptr::mtcarz
  fx5_run("visualize", c("logic_bar.R", "logic_bar2.R"), d, {
    session$setInputs(ubar_select = "cyl", ubar_horiz = "FALSE", ubar_title = "",
      ubar_xlabel = "", ubar_ylabel = "", ubar_barspace = .2,
      ncolbar = 0, nborbar = 0, nbarlabel = 0, nbarwidth = 0,
      bar2_select_x = "cyl", bar2_select_y = "am", bar2_horiz = "FALSE",
      bar2_beside = "TRUE", bar2_title = "", bar2_xlabel = "", bar2_ylabel = "",
      ncolbar2 = 0, nborbar2 = 0, nbarlabel2 = 0, nbarwidth2 = 0, bar2_barspace = .2)
    expect_type(output$ubar_plot_2, "list")
    expect_type(output$bbar_plot_2, "list")
    expect_equal(.GlobalEnv$.fx5_bars$ubar_plot_2$height, table(x = d$cyl))
    expect_equal(.GlobalEnv$.fx5_bars$bbar_plot_2$height, table(d$cyl, d$am))
    expect_equal(.GlobalEnv$.fx5_bars$ubar_plot_2$width, 1)
    expect_equal(.GlobalEnv$.fx5_bars$bbar_plot_2$width, 1)
  })
})

test_that("R1: supported BP function terms match olsrr and unsupported combinations validate", {
  fx5_run("olsrr", c("logic_regress.R", "logic_hetero.R"), mtcars, {
    f <- "mpg ~ log(disp) + factor(am)"
    session$setInputs(regress_fmla = f, submit_regress = 1)
    ref <- lm(as.formula(f), mtcars)
    tick <- 0
    for (prev in c(TRUE, FALSE)) {
      for (vars in list("log(disp)", c("log(disp)", "factor(am)1"))) {
        tick <- tick + 1
        session$setInputs(bp_use_prev = prev, het_bp_fmla = f, het_bp_fv = "FALSE",
          het_bp_rhs = "FALSE", het_bp_mult = "TRUE", het_bp_padj = "bonferroni",
          het_bp_vars = vars, submit_het_bp = tick)
        direct <- tryCatch(olsrr::ols_test_breusch_pagan(ref, FALSE, FALSE, TRUE, "bonferroni", vars), error = identity)
        if (inherits(direct, "error")) {
          err <- tryCatch(output$het_bp_out, error = identity)
          expect_s3_class(err, "shiny.silent.error")
          expect_match(conditionMessage(err), "try fitted values = TRUE", fixed = TRUE)
        } else {
          expect_equal(result_bp(), direct)
          expect_equal(fx5_text(output$het_bp_out), fx5_text(capture.output(print(direct))))
        }
      }
      tick <- tick + 1
      session$setInputs(het_bp_fv = "TRUE", het_bp_vars = character(), submit_het_bp = tick)
      expect_equal(result_bp(), olsrr::ols_test_breusch_pagan(ref, multiple = TRUE, p.adj = "bonferroni"))
    }
  }, initial = list(bp_use_prev = TRUE, het_bp_fv = "TRUE", het_f_fv = "TRUE", f_use_prev = TRUE,
    het_score_fv = "TRUE", score_use_prev = TRUE))
})

test_that("rx6 Y1: a formula that fails to fit doesn't end the session on previous-model paths", {
  fx5_run("olsrr", c("logic_regress.R", "logic_regdiag.R", "logic_hetero.R"), mtcars, {
    session$setInputs(regress_fmla = "mpg ~ wt", submit_regress = 1)
    session$setInputs(resreg_use_prev = TRUE, bp_use_prev = TRUE, het_bp_fv = "FALSE")
    session$setInputs(regress_fmla = "mpg ~ wtt", submit_regress = 2)
    expect_false(session$isClosed())
    session$setInputs(regress_fmla = "mpg ~ wt + hp", submit_regress = 3)
    expect_false(session$isClosed())
    expect_equal(coef(model()), coef(lm(mpg ~ wt + hp, mtcars)))
  }, initial = list(resreg_use_prev = FALSE, bp_use_prev = FALSE, het_bp_fv = "TRUE",
                    het_f_fv = "TRUE", f_use_prev = FALSE, het_score_fv = "TRUE",
                    score_use_prev = FALSE))
})

test_that("rx6 Y2: BP with no submitted model shows no misleading function-term message", {
  fx5_run("olsrr", c("logic_regress.R", "logic_hetero.R"), mtcars, {
    session$setInputs(bp_use_prev = TRUE, het_bp_fv = "TRUE", het_bp_rhs = "FALSE",
                      het_bp_mult = "FALSE", het_bp_padj = "none", submit_het_bp = 1)
    err <- tryCatch(output$het_bp_out, error = identity)
    if (inherits(err, "error")) expect_false(grepl("function terms", conditionMessage(err)))
    expect_false(session$isClosed())
  }, initial = list(bp_use_prev = TRUE, het_bp_fv = "TRUE", het_f_fv = "TRUE",
                    f_use_prev = FALSE, het_score_fv = "TRUE", score_use_prev = FALSE))
})
