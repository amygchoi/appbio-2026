
de <- read.csv("csv/deseq2.csv")

# Select significant genes
deg <- subset(de, !is.na(padj) & padj < 0.05)

# Separate upregulated and downregulated genes
up <- subset(deg, log2foldchange > 0)
down <- subset(deg, log2foldchange < 0)

# Save gene lists
write.csv(up, "csv/up.csv", row.names = FALSE)
write.csv(down, "csv/down.csv", row.names = FALSE)

cat("Upregulated genes:", nrow(up), "\n")
cat("Downregulated genes:", nrow(down), "\n")
