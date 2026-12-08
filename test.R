library(readr)
library(dplyr)
library(ggplot2)
library(plotly)
library(htmlwidgets)
library(jsonlite)
library(lubridate)


temp <- read.csv("uzhorod_temperature.csv") 
temp2 <- read.csv("uzhorod_temperature_2.csv")

temp <- temp %>%
  rbind(temp2) %>%
  arrange(date)


View(temp)



