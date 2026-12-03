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
  mutate(year = as.numeric(substr(month, 1, 4))) # This is the first year of the first chart appearance

nrow(songs)

# Define which columns define a song as soft and harsh
features <- c("emotion_love", "emotion_caring", "emotion_joy", "emotion_sadness",
              "emotion_anger", "emotion_annoyance", "emotion_neutral",
              "sentiment_positive", "sentiment_negative", "detox_toxicity",
              "detox_insult", "ll_explicit_language")

# Look before modelling
songs$decade <- floor(songs$year / 10) * 10
aggregate(songs[, features], by = list(decade = songs$decade), FUN = mean)

# Set up training and testing on older data
train <- songs %>% filter(year < 2015)
test <- songs %>% filter(year >= 2015)

# Regression tree to predict the release year from the lyrical scores
fml <- as.formula(paste("year ~", paste(features, collapse = " + ")))

model <- rpart(fml, data = train, method = "anova",
               control = rpart.control(cp = 0.005, minbucket = 100))

# Pruning using cross-validation
printcp(model)
best_cp <- model$cptable[which.min(model$cptable[, "xerror"]), "CP"]
pruned <- prune(model, cp = best_cp)

# Plot
rpart.plot(pruned, type = 4, extra = 101, fallen.leaves = TRUE,
           main = "Predicting song year from lyric scores")

# Importance
round(pruned$variable.importance, 1)

# Recent songs
pred <- predict(pruned, test)
cat("Test RMSE (years):", sqrt(mean((pred - test$year)^2)), "\n")
cat("Test R-squared:   ", 1 - sum((pred - test$year)^2) /
                              sum((test$year - mean(test$year))^2), "\n")
