#install.packages(c("rpart", "rpart.plot", "dplyr"))

library(dplyr)
library(rpart)
library(rpart.plot)

# Load
df <- read.csv("monthly.csv", stringsAsFactors = FALSE)

# Remove duplicate rows and add decade bins
songs <- df %>%
  filter(lyrics_available == 1, !is.na(emotion_love)) %>%
  arrange(month) %>%
  distinct(title, artist, .keep_all = TRUE) %>%
  mutate(year = as.numeric(substr(month, 1, 4)),
         decade = paste0(floor(year / 10) * 10, "s"))

# Define which columns define a song as soft and harsh
features <- c("emotion_love", "emotion_caring", "emotion_joy", "emotion_sadness",
              "emotion_anger", "emotion_annoyance", "emotion_neutral",
              "sentiment_positive", "sentiment_negative", "detox_toxicity",
              "detox_insult", "ll_explicit_language")

fml <- as.formula(paste("decade ~", paste(features, collapse = " + ")))

# Build the tree using minimum songs per genre per decade to 30
genre_tree_decade <- function(genre = "All", min_per_decade = 30) {
  # Use all songs if no genre given
  g <- if (genre == "All") songs else songs %>% filter(primary_genre == genre)
  # Remove decades where there are fewer than min_per_decade (30)
  keep <- names(which(table(g$decade) >= min_per_decade))
  g <- g %>% filter(decade %in% keep)
  g$decade <- factor(g$decade, levels = sort(keep))

  if (nlevels(g$decade) < 2) {
    message("'", genre, "' has fewer than 2 decades with at least ",
            min_per_decade, " songs. Try lowering the min_per_decade.")
    return (invisible(NULL))
  }

  set.seed(42)

  model <- rpart(fml, data = g, method = "class",
                 control = rpart.control(cp = 0.005,
                                         minbucket = max(20, round(nrow(g) * 0.02))))

  best_cp <- model$cptable[which.min(model$cptable[, "xerror"]), "CP"]
  pruned <- prune(model, cp = best_cp)

  # Baseline accuracy is the biggest decade
  baseline_acc <- max(prop.table(table(g$decade)))
  cv_acc <- 1 - min(model$cptable[, "xerror"]) * (1 - baseline_acc)

  # Print statistics with tree
  cat("-----genre-----")
  print(table(g$decade))
  cat("Baseline accuracy (guess biggest decade):", round(baseline_acc, 3), "\n")
  cat("Cross-validated accuracy of tree:        ", round(cv_acc, 3), "\n")

  if (nrow(pruned$frame) == 1) {
    message("No useful splits found: lyric scores don't separate decades here.")
    return(invisible(pruned))
  }

  rpart.plot(pruned, type = 4, extra = 104, fallen.leaves = TRUE,
             main = paste("Decade from lyric scores:", genre))

  cat("\n Variable importance:\n")
  print(round(pruned$variable.importance, 1))

  invisible(pruned)
}

# Get the mean of each decade by genre
decade_means <- function(genre) {
  songs %>%
    filter(primary_genre == genre) %>%
    group_by(decade) %>%
    summarise(n = n(),
              love = mean(emotion_love),
              anger = mean(emotion_anger),
              toxicity = mean(detox_toxicity),
              explicit = mean(ll_explicit_language),
              .groups = "drop")
}
