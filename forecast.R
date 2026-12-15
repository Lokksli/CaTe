library(readr)
library(dplyr)
library(tidyr)
library(ggplot2)
library(lubridate)
library(caret)
library(ranger)

set.seed(42)

# Read temperature data
temp <- read.csv("uzhorod_temperature.csv") %>%
  mutate(date = as.POSIXct(date, format = "%Y-%m-%d %H:%M:%S"))

temp2 <- read.csv("uzhorod_temperature_2.csv") %>%
  mutate(date = as.POSIXct(date, format = "%Y-%m-%d %H:%M:%S"))

# Combine datasets
temp <- bind_rows(temp, temp2) %>%
  arrange(date) %>%
  distinct(date, .keep_all = TRUE)

historical_raw <- temp %>%
  filter(date < as.POSIXct("2026-01-01")) %>%
  arrange(date)

data <- historical_raw %>%
  mutate(
    year = year(date),
    month = month(date),
    day = day(date),
    hour = hour(date),
    
    temp_previous_1 = lag(temperature_c, 1),
    temp_previous_2 = lag(temperature_c, 2),
    temp_previous_3 = lag(temperature_c, 3),
    temp_previous_5 = lag(temperature_c, 5)
  ) %>%
  drop_na()

feature_cols <- c(
  "year", "month", "day", "hour",
  "temperature_c",
  "temp_previous_1",
  "temp_previous_2",
  "temp_previous_3",
  "temp_previous_5"
)

x_train <- data[, feature_cols]
y_train <- data$temperature_c

ctrl <- trainControl(
  method = "cv",
  number = 5
)

set.seed(42)

fit <- train(
  x = x_train,
  y = y_train,
  method = "ranger",
  metric = "RMSE",
  trControl = ctrl,
  
  tuneGrid = expand.grid(
    mtry = 5,
    splitrule = "extratrees",
    min.node.size = 5
  ),
  
  num.trees = 300,
  importance = "permutation"
)

print(fit)


dates <- seq.Date(
  from = as.Date("2026-01-01"),
  to = as.Date("2026-12-31"),
  by = "day"
)

hours <- c(2, 8, 14, 20, 23)

future_dates <- data.frame(
  date = rep(dates, each = length(hours)),
  hour = rep(hours, times = length(dates))
)

future_dates$date <- as.POSIXct(
  paste(
    future_dates$date,
    sprintf("%02d:00:00", future_dates$hour)
  ),
  format = "%Y-%m-%d %H:%M:%S"
)

future_dates <- future_dates %>%
  arrange(date)

history_temps <- historical_raw$temperature_c
history_temps <- history_temps[!is.na(history_temps)]

if (length(history_temps) < 5) {
  stop("Not enough historical temperatures for lag features")
}

predictions <- numeric(nrow(future_dates))

for (i in seq_len(nrow(future_dates))) {
  
  current_date <- future_dates$date[i]
  
  new_data <- data.frame(
    year = year(current_date),
    month = month(current_date),
    day = day(current_date),
    hour = hour(current_date),
    
    temp_previous_1 = history_temps[length(history_temps)],
    temp_previous_2 = history_temps[length(history_temps) - 1],
    temp_previous_3 = history_temps[length(history_temps) - 2],
    temp_previous_5 = history_temps[length(history_temps) - 4]
  )
  
  predictions[i] <- predict(fit, new_data)
  
  # Add prediction to history for the next forecast
  history_temps <- c(history_temps, predictions[i])
}



forecast_2026 <- data.frame(
  date = future_dates$date,
  temperature_c = predictions
)

write.csv(
  forecast_2026,
  "uzhorod_forecast_2026.csv",
  row.names = FALSE
)

print(head(forecast_2026))

pr <- ggplot(forecast_2026, aes(x = date, y = temperature_c)) +
  geom_line() +
  labs(
    title = "Uzhhorod Temperature Forecast 2026",
    x = "Date",
    y = "Temperature (°C)"
  ) +
  theme_minimal()

print(pr)


importance <- varImp(fit)

print(importance)

plot(importance)