# reshape the comparison table
performance <- comparison %>%
  pivot_longer(
    cols = c(edgeR, DESeq2),
    names_to = "Method",
    values_to = "Count"
  ) %>%
  pivot_wider(
    names_from = Metric,
    values_from = Count
  ) %>%
  mutate(
    Accuracy = (TP + TN) / (TP + FP + TN + FN),
    Precision = TP / (TP + FP),
    Recall = TP / (TP + FN),
    F1_score = 2 * (Precision * Recall) / (Precision + Recall)
  ) %>%
  select(Method, Accuracy, Precision, Recall, F1_score)

# print performance metrics
print(performance)