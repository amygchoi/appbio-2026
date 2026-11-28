library(dplyr)
library(readr)
library(tidyr)

# get the simulation data
sim <- read_csv("simulated_counts.csv")

# filter what we need
truth <- sim %>%
  select(id, status, filter)

# load edgeR results
edger <- read_csv("edger.csv")

# load DESeq2 results
deseq2 <- read_csv("deseq2.csv")

# counting the conditions
calculate_TP_FP_TN_FN <- function(result, truth) {

  df <- truth %>%
    left_join(
      result %>% select(id, FDR),
      by = "id"
    ) %>%
    mutate(
      actual = status == "changed",
      predicted = !is.na(FDR) & FDR < 0.05
    )

  TP <- sum(df$actual & df$predicted)
  FP <- sum(!df$actual & df$predicted)
  TN <- sum(!df$actual & !df$predicted)
  FN <- sum(df$actual & !df$predicted)

  return(c(TP = TP, FP = FP, TN = TN, FN = FN))
}

edger_result <- calculate_TP_FP_TN_FN(edger, truth)

deseq2_result <- calculate_TP_FP_TN_FN(deseq2, truth)

# save in comparison table
comparison <- data.frame(
  Metric = c("TP", "FP", "TN", "FN"),
  edgeR = as.numeric(edger_result),
  DESeq2 = as.numeric(deseq2_result)
)

