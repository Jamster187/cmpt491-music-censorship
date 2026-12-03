#install.packages(c("rpart", "rpart.plot", "dplyr"))

library(dplyr)
library(rpart)
library(rpart.plot)

# Load
df <- read.csv("monthly.csv", stringsAsFactors = FALSE)

# Remove duplicate rows and add era bins
songs <- df %>%
  filter(lyrics_available == 1, !is.na(emotion_love)) %>%
  arrange(month) %>%
  distinct(title, artist, .keep_all = TRUE) %>%
  mutate(year = as.numeric(substr(month, 1, 4)),
         era = cut(year,
                      breaks = c(-Inf, 1979, 1999, Inf),
                      labels = c("pre-1980", "1980-1999", "2000 and later")))

# Define which columns define a song as soft and harsh
features <- c("emotion_love", "emotion_caring", "emotion_joy", "emotion_sadness",
              "emotion_anger", "emotion_annoyance", "emotion_neutral",
              "sentiment_positive", "sentiment_negative", "detox_toxicity",
              "detox_insult", "ll_explicit_language")

fml <- as.formula(paste("era ~", paste(features, collapse = " + ")))

# Build the tree using minimum songs per genre per era to 30
genre_tree_era <- function(genre = "All", min_per_era = 30) {
  # Use all songs if no genre given
  g <- if (genre == "All") songs else songs %>% filter(primary_genre == genre)
  # Remove eras where there are fewer than min_per_era (30)
  keep <- names(which(table(g$era) >= min_per_era))
  g <- g %>% filter(era %in% keep)
  g$era <- factor(g$era, levels = intersect(levels(songs$era), keep))

  if (nlevels(g$era) < 2) {
    message("'", genre, "' has fewer than 2 era with at least ",
            min_per_era, " songs. Try lowering the min_per_era.")
    return (invisible(NULL))
  }

  set.seed(42)

  model <- rpart(fml, data = g, method = "class",
                 control = rpart.control(cp = 0.005,
                                         minbucket = max(20, round(nrow(g) * 0.02))))

  best_cp <- model$cptable[which.min(model$cptable[, "xerror"]), "CP"]
  pruned <- prune(model, cp = best_cp)

  # Baseline accuracy is the biggest era
  baseline_acc <- max(prop.table(table(g$era)))
  cv_acc <- 1 - min(model$cptable[, "xerror"]) * (1 - baseline_acc)

  # Print statistics with tree
  cat("-----genre-----")
  print(table(g$era))
  cat("Baseline accuracy (guess biggest era):", round(baseline_acc, 3), "\n")
  cat("Cross-validated accuracy of tree:     ", round(cv_acc, 3), "\n")

  if (nrow(pruned$frame) == 1) {
    message("No useful splits found: lyric scores don't separate eras here.")
    return(invisible(pruned))
  }

  rpart.plot(pruned, type = 4, extra = 104, fallen.leaves = TRUE,
             main = paste("Era from lyric scores:", genre))

  cat("\n Variable importance:\n")
  print(round(pruned$variable.importance, 1))

  invisible(pruned)
}

# Get the mean of each era by genre
era_means <- function(genre) {
  songs %>%
    filter(primary_genre == genre) %>%
    group_by(era) %>%
    summarise(n = n(),
              love = mean(emotion_love),
              anger = mean(emotion_anger),
              toxicity = mean(detox_toxicity),
              explicit = mean(ll_explicit_language),
              .groups = "drop")
}
