library(readr)
library(dplyr)
library(tidyr)
library(DT)
library(ggplot2)
library(plotly)
library(htmlwidgets)
library(jsonlite)
library(lubridate)
library(caret)
set.seed(42)


# Collecting command line arguments
args <- commandArgs(trailingOnly = TRUE)
mode       <- if (length(args) > 0) args[1] else "raw"
start_date <- if (length(args) > 1) as.numeric(args[2])else NULL
end_date   <- if (length(args) > 2) as.numeric(args[3]) else NULL

print(paste("Mode:", mode))


# Reading temp csv file
temp <- read.csv("uzhorod_temperature.csv") %>%
  mutate(
    date = as.POSIXct(date, format = "%Y-%m-%d %H:%M:%S")
  ) %>%
  arrange(date)

temp2 <- read.csv("uzhorod_temperature_2.csv") %>%
  mutate(
    date = as.POSIXct(date, format = "%Y-%m-%d %H:%M:%S")
  ) %>%
  arrange(date)


temp <- temp %>%
  rbind(temp2) %>%
  arrange(date)

data <- temp %>%
  arrange(date) %>%
  mutate(
    year = year(date),
    month = month(date),
    day = day(date),
    hour = hour(date),
    temp_previous_1 = lag(temperature_c, 1),
    temp_previous_3 = lag(temperature_c, 2),
    temp_previous_6 = lag(temperature_c, 3),
    temp_previous_24 = lag(temperature_c, 5)
  ) %>%
  drop_na()


fit_category <- function(split_year) {
  
  train_df <- data %>% filter(date < split_year)
  test_df <- data %>% filter(date >= split_year)
  
  feature_cols <- c(
    "year", "month", "day", "hour",
    "temp_previous_1",
    "temp_previous_2",
    "temp_previous_3",
    "temp_previous_5"
  )
  x_train <- train_df[, feature_cols]
  x_test  <- test_df[, feature_cols]
  
  ctrl <- trainControl(method = "cv", number=5)
  
  set.seed(42)
  
  fit <- train(
    x = x_train,
    y = train_df$temperature_c,
    method = "ranger",
    metric = "RMSE",
    trControl = ctrl,
    num.trees = 50,
    importance = "permutation"
  )
  
  predictions <- predict(fit, x_test)
  
  list(
    fit = fit,
    rmse = sqrt(mean((test_df$temperature_c - predictions)^2)),
    mae = mean(abs(test_df$temperature_c - predictions)),
    predictions = predictions,
    actual = test_df$temperature_c
  )
}

result <- fit_category(as.POSIXct("2020-01-01"))

print(result$fit)
print(result$rmse)
print(result$mae)



