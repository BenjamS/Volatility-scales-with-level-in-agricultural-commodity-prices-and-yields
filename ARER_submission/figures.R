# Draw the two manuscript exhibits from the baseline summaries.
suppressPackageStartupMessages({
  library(ggplot2)
  library(patchwork)
})

make_figures <- function(folder) {
  items <- read.csv(file.path(folder, "items.csv"), stringsAsFactors = FALSE)
  models <- read.csv(file.path(folder, "models.csv"))
  files <- file.path(folder, c("scaling.pdf", "logged.pdf"))
  if (any(file.exists(files))) stop("Figure files already exist.")
  groups <- c("Animal products", "Cereals & starchy roots", "Fruit & vegetables",
              "Industrial/feed/non-food", "Pulses, nuts, oils", "Sugar, spices, stimulants")
  items$group <- factor(items$group, levels = groups)
  stopifnot(!anyNA(items$group))
  colors <- c("#1879AB", "#ECAA22", "#238561", "#595B77", "#AF568C", "#CC5427")
  shapes <- c(21:25, 4)
  titles <- c(A = "Export price (constant 2014-16 USD/kg)",
              B = "Producer price (constant 2014-16 USD/hectare)",
              C = "Producer price (constant 2014-16 USD/kg)",
              D = "Yield (kg/ha)")
  style <- theme_bw(base_size = 9) +
    theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(
            colour = "#E6E9EC", linewidth = 0.25),
          panel.border = element_rect(colour = "#8694A2", linewidth = 0.4),
          axis.text = element_text(size = 8), axis.title = element_text(size = 8.5),
          plot.title = element_text(size = 8.4, face = "bold", hjust = 0),
          plot.subtitle = element_text(size = 7.8, margin = margin(b = 4)),
          plot.margin = margin(4, 5, 5, 4))

  # Fixed label anchors for the 11 named export items in the source.
  labels <- data.frame(
    Item = c("Vanilla, raw", "Raw silk (not thrown)", "Cocoa butter, fat and oil",
             "Coffee, green", "Cocoa beans", "Natural Rubber", "Soya bean oil",
             "Coffee, decaffeinated or roasted", "Soya beans", "Flour of maize", "Maize (corn)"),
    tx = c(3.54, 2.20, 1.15, 0.32, -0.17, -0.68, -1.24, 4.27, 0.53, 0.35, -0.27),
    ty = c(3.45, 2.43, 1.80, 1.26, 0.71, 0.15, -0.46, -1.61, -3.11, -3.69, -4.23))
  points <- merge(labels, subset(items, panel == "A"), by = "Item")
  stopifnot(nrow(points) == nrow(labels))
  points$justify <- as.numeric(points$tx < log(points$mean_level) |
                                points$Item == "Coffee, decaffeinated or roasted")
  points$end <- ifelse(points$Item == "Coffee, decaffeinated or roasted", 2.35,
                       points$tx + ifelse(points$justify == 1, 0.04, -0.04))

  panel_plot <- function(id) {
    dat <- items[items$panel == id, ]
    fit <- models[models$panel == id & models$figure == 1, ]
    subtitle <- sprintf("N = %d    Adj. R² = %.2f    Slope = %.2f    Intercept = %.2f",
                        fit$N, fit$adjR2, fit$slope, fit$intercept)
    g <- ggplot(dat, aes(log(mean_level), log(sd_change))) +
      geom_smooth(method = "lm", formula = y ~ x, se = FALSE,
                  colour = "#2056A4", linewidth = 0.65) +
      geom_point(aes(fill = group, shape = group), size = 1.8, stroke = 0.35,
                 colour = "#1B2229", alpha = 0.73) +
      scale_fill_manual(values = colors, drop = FALSE) +
      scale_shape_manual(values = shapes, drop = FALSE) +
      labs(title = paste0(id, ") ", titles[[id]]), subtitle = subtitle,
           x = "Nat. log of mean", y = "Nat. log of stand. dev.") +
      style + theme(legend.position = "none")
    if (id == "A") {
      g <- g + geom_segment(data = points, aes(xend = end, yend = ty),
                            colour = "#475563", linewidth = 0.28) +
        geom_text(data = points, aes(x = tx, y = ty, label = Item, hjust = justify),
                  size = 2.65, colour = "#1A2530")
    }
    g
  }
  # Place the legend in the fourth cell of the lower grid.
  key <- data.frame(group = factor(groups, levels = groups), y = 6:1)
  legend <- ggplot(key, aes(0, y)) +
    geom_point(aes(shape = group, fill = group), size = 2.25, stroke = 0.4) +
    scale_fill_manual(values = colors) + scale_shape_manual(values = shapes) +
    geom_text(aes(label = group), x = 0.09, hjust = 0, size = 3) +
    coord_cartesian(xlim = c(-0.19, 1), ylim = c(0, 7)) +
    theme_void() + theme(legend.position = "none")
  first <- wrap_plots(panel_plot("A"), panel_plot("B"), panel_plot("C"),
                      panel_plot("D"), legend, design = "AA\nBC\nDE",
                      heights = c(1.55, 1, 1)) +
    plot_annotation(
      title = "Empirical evidence of fluctuation scaling in agricultural commodity markets",
      subtitle = "FAO price and yield series 1961-2024, dollar values in constant 2014-16 USD",
      theme = theme(plot.title = element_text(size = 11, face = "bold"),
                    plot.subtitle = element_text(size = 9)))
  items$label <- paste0(items$panel, ") ", sub("hectare", "ha", titles[items$panel]))
  second <- ggplot(items, aes(mean_log, log(sd_log))) +
    geom_smooth(method = "lm", formula = y ~ x, se = FALSE,
                colour = "#2056A4", linewidth = 0.6) +
    geom_point(size = 0.65) + facet_wrap(~label, scales = "free_x", ncol = 2) +
    labs(x = "Mean of logged series", y = "Standard deviation of logged series (log scale)") +
    style + theme(strip.background = element_blank(),
                  strip.text = element_text(hjust = 0, size = 8.5, face = "bold"),
                  panel.spacing = grid::unit(12, "pt"))
  ggsave(files[1], first, device = cairo_pdf, width = 6.5, height = 7.55)
  ggsave(files[2], second, device = cairo_pdf, width = 6.5, height = 4.6)
}

