# Zooming in on the years around COVID-19 (August 2018 - August 2022)

# Load and Filter
df <- read.csv("monthly.csv", stringsAsFactors = FALSE)

d <- df[df$lyrics_available == 1 & !is.na(df$emotion_love),]
d$date <- as.Date(paste0(d$month, "-01"))

w <- d[d$date >= as.Date("1967-05-01") & d$date <= as.Date("1972-05-01"),]

# Dropping December to remove joy inflation caused by Christmas songs
w <- w[format(w$date, "%m") != "12",]

scores <- c("emotion_love", "emotion_joy", "emotion_sadness", "emotion_anger",
            "detox_toxicity", "ll_explicit_language")

# Get monthly average
monthly <- aggregate(w[, scores], by = list(date = w$date), FUN = mean)
monthly <- monthly[order(monthly$date), ]

# Plot
par(mfrow = c(2, 3))
for (s in scores) {
  y <- monthly[[s]]
  smooth <- as.numeric(stats::filter(y, rep(1/3, 3), sides = 2))
  plot(monthly$date, y, type = "l", col = "grey70",
       main = s, xlab = "", ylab = "mean score")
  lines(monthly$date, smooth, lwd = 2)
  abline(v = as.Date("1969-05-01"), lty = 2, col = "red")
}
par(mfrow = c(1, 1))

# Compare before, during, after
w$period <- cut(w$date,
                breaks = as.Date(c("1967-05-01", "1969-05-01", "1970-05-01", "1972-05-01")),
                labels = c("Before (May 1967-Apr 1969)",
                           "Event (May 1969-May 1970)",
                           "After (Jun 1970-May 1972)"),
                right = FALSE)

period_means <- aggregate(w[, scores], by = list(period = w$period), FUN = mean)
print(period_means, digits = 3)
table(w$period)
