
library(ggplot2)

# Load enrichment results
up <- read.csv("csv/gprofiler_up.csv")
down <- read.csv("csv/gprofiler_down.csv")

# Select the top 10 GO Biological Process terms
top_terms <- function(df) {
    df <- subset(df, source == "GO:BP" & p_value < 0.05)
    head(df[order(df$p_value), ], 10)
}

up <- top_terms(up)
down <- top_terms(down)

# Calculate signed enrichment scores
up$score <- -log10(up$p_value)
down$score <- log10(down$p_value)

# Combine results
df <- rbind(up, down)

# Add GO IDs to term names
df$term <- paste0(df$name, " (", df$native, ")")

# Order terms by signed score
df$term <- reorder(df$term, df$score)

#print(df[, c("term", "score", "p_value")])
#sstr(df)

# Assign colors based on direction
df$direction <- ifelse(df$score > 0, "Up", "Down")

# Create diverging bar plot
p <- ggplot(df, aes(x = score, y = term, fill = direction)) +
    geom_col(width = 0.7) +
    geom_vline(xintercept = 0, linetype = "dashed") +
    scale_fill_manual(values = c(
        "Up" = "firebrick",
        "Down" = "steelblue"
    )) +
    labs(
        title = "GO BP ORA",
        subtitle = "Top enriched terms in up- and downregulated genes",
        x = "Signed -log10(adjusted p-value)",
        y = "GO Biological Process"
    )

dir.create("plots", showWarnings = FALSE)

ggsave("plots/enrichment_updown.png",
       plot = p,
       width = 12,
       height = 9,
       dpi = 300)