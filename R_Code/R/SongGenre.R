#install.packages(c("rpart", "rpart.plot", "dplyr"))

library(dplyr)
library(rpart)
library(rpart.plot)

# Load
df <- read.csv("monthly.csv", stringsAsFactors = FALSE)

# Remove duplicate rows containing the same song on different charting months
songs <- df %>%
  filter(lyrics_available == 1, !is.na(emotion_love)) %>%
  arrange(month) %>%
  distinct(title, artist, .keep_all = TRUE) %>%
  mutate(year = as.numeric(substr(month, 1, 4)))

# Define which columns define a song as soft and harsh
features <- c("emotion_love", "emotion_caring", "emotion_joy", "emotion_sadness",
              "emotion_anger", "emotion_annoyance", "emotion_neutral",
              "sentiment_positive", "sentiment_negative", "detox_toxicity",
              "detox_insult", "ll_explicit_language")

fml <- as.formula(paste("year ~", paste(features, collapse = " + ")))

# Look at the different primary genres there are
sort(table(songs$primary_genre), decreasing = TRUE)

# Build the decision tree by genre with a minimum threshold of 150 songs per genre
genre_tree <- function(genre, min_songs = 150) {

  g <- songs %>% filter(primary_genre == genre)

  if (nrow(g) < min_songs) {
    message("Only ", nrow(g), " songs in '", genre,
            "' - too few for a reliable tree (minimum is ", min_songs, ").")
    return(invisible(NULL))
  }

  set.seed(42)

  model <- rpart(fml, data = g, method = "anova",
                 control = rpart.control(cp = 0.005,
                                         minbucket = max(20, round(nrow(g) * 0.03)),
                                         xval = 10))

  best_cp <- model$cptable[which.min(model$cptable[, "xerror"]), "CP"]
  pruned <- prune(model, cp = best_cp)

  # Cross-validated R-squared: 1 - relative error at the chosen cp
  cv_r2 <- 1 - min(model$cptable[, "xerror"])

  cat("\n-----", genre, "-----\n")
  cat("Songs:", nrow(g), " | Years:", min(g$year), "\n")
  cat("Cross-validated R-squared:", round(cv_r2, 3), "\n")

  # No prediction found for this genre
  if (nrow(pruned$frame) == 1) {
    message("No useful splits found: lyric scores don't predict year in this genre.")
    return(invisible(pruned))
  }

  # Plot the tree
  rpart.plot(pruned, type = 4, extra = 101, fallen.leaves = TRUE,
             main = paste("Song year from lyric scores:", genre))

  cat("\nVariable importance:\n")
  print(round(pruned$variable.importance, 1))

  invisible(pruned)
}

