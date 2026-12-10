
library(ggplot2)

# Load enrichment results
df <- read.csv("csv/gprofiler.csv")

# Select GO Biological Process terms
go <- subset(df, source == "GO:BP" & p_value < 0.05)

# Select the top 10 most significant terms
go <- head(go[order(go$p_value), ], 10)

# Calculate enrichment significance
go$score <- -log10(go$p_value)

# Create bar plot
p <- ggplot(go, aes(x = reorder(name, score),
                    y = score)) +
    geom_col(fill = "steelblue") +
    coord_flip() +
    labs(
        title = "Top 10 GO Biological Processes",
        x = NULL,
        y = "-log10(adjusted p-value)"
    ) +
    theme_minimal()

# Save plot
dir.create("plots", showWarnings = FALSE)

ggsave("plots/enrichment.png",
       plot = p,
       width = 10,
       height = 6,
       dpi = 300)
