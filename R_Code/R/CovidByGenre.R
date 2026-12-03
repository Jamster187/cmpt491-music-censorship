# Per genre version of the COVID data program

rows_tab <- table(w$primary_genre, w$period)
uniq <- w[!duplicated(paste(w$title, w$artist, w$period)),]
uniq_tab <- table(uniq$primary_genre, uniq$period)
rows_tab
uniq_tab

covid_genre <- function(genre, min_unique = 50) {
  g <- w[w$primary_genre == genre, ]
  #u <- g[!duplicated(paste(g$title, g$artist, g$period)), ]
  #n_unique <- table(u$period)
  n_unique <- table(g$period)

  if (any(n_unique < min_unique)) {
    message("'", genre, "' has fewer than ", min_unique,
            " unique songs in at least one period:")
    print(n_unique)
    message("Results would be too noisy. Lower min_unique to override.")
    return(invisible(NULL))
  }

  cat("\n----", genre, "----\n")
  print(n_unique)
  res <- aggregate(g[, scores], by = list(period = g$period), FUN = mean)
  print(res, digits = 3)

  # Monthly plot with 3-month rolling average
  m <- aggregate(g[, scores], by = list(date = g$date), FUN = mean)
  m <- m[order(m$date), ]
  par(mfrow = c(2, 3))
  for (s in scores) {
    y <- m[[s]]
    plot(m$date, y, type = "l", col = "grey70", main = paste(genre, "-", s),
         xlab = "", ylab = "mean score")
    lines(m$date, as.numeric(stats::filter(y, rep(1/3, 3), sides = 2)), lwd = 2)
    abline(v = as.Date("2024-09-01"), lty = 2, col = "red")
  }
  par(mfrow = c(1, 1))
  invisible(res)
}
