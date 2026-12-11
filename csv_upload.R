library(readr)
library(dplyr)
library(ggplot2)
library(plotly)
library(htmlwidgets)
library(jsonlite)
library(lubridate)

args <- commandArgs(trailingOnly = TRUE)
file_name <- if (length(args) > 0) args[1] else stop("Wrong filename or filename is not provided")

if (!file.exists(file_name)) {
  stop(paste("File does not exist:", file_name))
}

u_data <- read.csv(file_name)

