# extract significantly differentially expressed genes from edgeR
edger_DEG <- edger %>%
  filter(FDR < 0.05) %>%
  select(id) %>%
  mutate(edgeR = TRUE)

# extract significantly differentially expressed genes from DESeq2
deseq2_DEG <- deseq2 %>%
  filter(FDR < 0.05) %>%
  select(id) %>%
  mutate(DESeq2 = TRUE)

# compare DEG results from both methods
DEG_comparison <- truth %>%
  select(id) %>%
  left_join(edger_DEG, by = "id") %>%
  left_join(deseq2_DEG, by = "id") %>%
  mutate(
    edgeR = coalesce(edgeR, FALSE),
    DESeq2 = coalesce(DESeq2, FALSE)
  )

# genes detected by both methods
common_DEG <- DEG_comparison %>%
  filter(edgeR == TRUE, DESeq2 == TRUE)

# genes detected only by edgeR
edger_only <- DEG_comparison %>%
  filter(edgeR == TRUE, DESeq2 == FALSE)

# genes detected only by DESeq2
deseq2_only <- DEG_comparison %>%
  filter(edgeR == FALSE, DESeq2 == TRUE)

# genes not detected by either method
not_detected <- DEG_comparison %>%
  filter(edgeR == FALSE, DESeq2 == FALSE)

# summarize the number of DEGs detected by each method
method_comparison <- data.frame(
  Category = c(
    "Both methods",
    "edgeR only",
    "DESeq2 only",
    "Neither method"
  ),
  Count = c(
    nrow(common_DEG),
    nrow(edger_only),
    nrow(deseq2_only),
    nrow(not_detected)
  )
)

print(method_comparison)

