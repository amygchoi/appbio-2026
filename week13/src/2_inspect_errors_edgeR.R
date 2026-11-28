# identify genes that were incorrectly classified by edgeR
edger_check <- truth %>%
  left_join(
    edger %>% select(id, FDR),
    by = "id"
  ) %>%
  mutate(
    actual = status == "changed",
    predicted = !is.na(FDR) & FDR < 0.05
  )

# extract False Positive genes
FP_genes_edgeR <- edger_check %>%
  filter(actual == FALSE, predicted == TRUE)

# extract False Negative genes
FN_genes_edgeR <- edger_check %>%
  filter(actual == TRUE, predicted == FALSE)

# inspect the original expression counts of FP genes
sim %>%
  filter(id %in% FP_genes_edgeR$id)

# inspect the original expression counts of FN genes
sim %>%
  filter(id %in% FN_genes_edgeR$id)

edger %>%
  filter(id %in% c(
    "GENE-5376",
    "GENE-8127",
    "GENE-248",
    "GENE-582"
  )) %>%
  select(id, baseMeanA, baseMeanB,
         log2FC, PValue, FDR)

