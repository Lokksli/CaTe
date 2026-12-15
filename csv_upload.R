
library(readr)
library(dplyr)
library(ggplot2)
library(plotly)
library(htmlwidgets)
library(jsonlite)
library(lubridate)

predictions <- read.csv("uzhorod_forecast_2026.csv")

predictions$date <- as.POSIXct(
  predictions$date,
  format = "%Y-%m-%d %H:%M:%S",
  tz = "Europe/Kyiv"
)

predictions <- predictions %>%
  arrange(date)

p <- ggplot(
  predictions,
  aes(
    x = date,
    y = temperature_c
  )
) +
  geom_line(color = "#2C7FB8",
            linewidth = 0.4) +
  labs(
    title = "Uzhhorod Temperature Forecast 2026",
    x = "Date",
    y = "Temperature (°C)"
  ) +
  theme_minimal()




predictions_average <- predictions %>%
  mutate(
    day = as.Date(date)
  ) %>%
  group_by(day) %>%
  summarise(
    temperature_c = mean(
      temperature_c,
      na.rm = TRUE
    )
  ) %>%
  rename(
    date = day
  )





p_average <- ggplot(
  predictions_average,
  aes(
    x = date,
    y = temperature_c
  )
) +
  geom_line(
    color = "#2C7FB8",
    linewidth = 0.4
  ) +
  labs(
    title = "Uzhhorod Temperature Forecast 2026",
    x = "Date",
    y = "Temperature (°C)"
  ) +
  theme_minimal()


fig <- ggplotly(p) %>%
  layout(
    autosize = TRUE
  )
saveWidget(
  fig,
  "templates/predictions.html",
  selfcontained = FALSE
)

fig <- ggplotly(p_average) %>%
  layout(
    autosize = TRUE
  )
saveWidget(
  fig,
  "templates/predictions_average.html",
  selfcontained = FALSE
)
