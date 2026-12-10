
library(clusterProfiler)
library(org.Hs.eg.db)
library(enrichplot)
library(ggplot2)

# Load DESeq2 results
de <- read.csv("csv/deseq2.csv")

# Keep genes eligible for significance testing
de <- subset(de, !is.na(padj) & !is.na(name))

# Select differentially expressed genes
up <- subset(de, padj < 0.05 & log2foldchange > 0)
down <- subset(de, padj < 0.05 & log2foldchange < 0)

# Background genes
background <- unique(de$name)

dir.create("plots", showWarnings = FALSE)

# GO enrichment function
run_enrichment <- function(genes, label) {

    result <- enrichGO(
        gene = unique(genes),
        universe = background,
        OrgDb = org.Hs.eg.db,
        keyType = "SYMBOL",
        ont = "BP",
        pAdjustMethod = "BH",
        pvalueCutoff = 0.05,
        qvalueCutoff = 0.05
    )

    write.csv(
        as.data.frame(result),
        paste0("csv/enrichment_", label, ".csv"),
        row.names = FALSE
    )

    if (nrow(as.data.frame(result)) > 0) {
        p <- dotplot(result, showCategory = 15) +
            ggtitle(paste("GO enrichment:", label))

        ggsave(
            paste0("plots/enrichment_", label, ".png"),
            plot = p,
            width = 10,
            height = 8,
            dpi = 300
        )
    } else {
        message("No significant terms: ", label)
    }
}

run_enrichment(up$name, "up")
run_enrichment(down$name, "down")
