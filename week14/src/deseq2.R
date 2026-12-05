#!/usr/bin/env Rscript
# ---------------------------------------------------------------------------
# RNA-seq differential expression with DESeq2
#
# Usage:
#   Rscript deseq2_analysis.R [options]
#
# Options (all optional):
#   --design     sample design file      (default: design.csv)
#   --counts     gene count file         (default: gene_counts.csv)
#   --output     output file             (default: deseq2.csv)
#   --mincount   min total count/gene    (default: 10)
#   --pval       p-value cutoff          (default: 5; values > 1 are read as
#                                         percent, so 5 -> 0.05; 0.01 -> 0.01)
#   --condition  design column with the two groups (default: group)
#   --samplecol  design column whose values match the count-file column
#                names (default: auto-detect, e.g. "srr" or "sample")
#   --ref        reference level (group A); default = first level alphabetically
#
# Input formats:
#   design.csv       one row per sample, a column with the group (default
#                    "group"), and a column matching the count-file headers.
#                    If a "sample" column exists it is used for the labels of
#                    the normalized-count columns in the output.
#   gene_counts.csv  first column = gene IDs; sample columns = raw integer
#                    counts; any extra non-sample columns (e.g. gene_name)
#                    are kept in the output
#
# Example:
#   Rscript deseq2_analysis.R --design my_design.csv --counts my_counts.csv \
#       --output result.csv --mincount 20 --pval 1
# ---------------------------------------------------------------------------

suppressPackageStartupMessages(library(DESeq2))

# ---- 1. Command-line parsing (base R, no extra dependencies) --------------
defaults <- list(
  design    = "design.csv",
  counts    = "gene_counts.csv",
  output    = "deseq2.csv",
  mincount  = "10",
  pval      = "5",
  condition = "group",
  samplecol = NA,
  ref       = NA
)

args <- commandArgs(trailingOnly = TRUE)
opts <- defaults

if ("--help" %in% args || "-h" %in% args) {
  cat(readLines(sub("--file=", "", grep("--file=", commandArgs(), value = TRUE)),
                n = 25)[2:25], sep = "\n")
  quit(status = 0)
}

i <- 1
while (i <= length(args)) {
  key <- sub("^--", "", args[i])
  if (!grepl("^--", args[i]) || !(key %in% names(defaults)) || i == length(args)) {
    stop("Invalid or incomplete argument: ", args[i],
         "\nValid options: ", paste0("--", names(defaults), collapse = ", "))
  }
  opts[[key]] <- args[i + 1]
  i <- i + 2
}

mincount <- as.numeric(opts$mincount)
pval     <- as.numeric(opts$pval)
if (is.na(mincount) || mincount < 0) stop("--mincount must be a non-negative number")
if (is.na(pval) || pval <= 0)        stop("--pval must be a positive number")
if (pval > 1) pval <- pval / 100     # 5 -> 0.05 (percent style)
if (pval > 1)                        stop("--pval must be <= 100")

cat("=== DESeq2 analysis ===\n")
cat("Design file : ", opts$design, "\n", sep = "")
cat("Counts file : ", opts$counts, "\n", sep = "")
cat("Output file : ", opts$output, "\n", sep = "")
cat("Min count   : ", mincount, "\n", sep = "")
cat("P-value cut : ", pval, "\n\n", sep = "")

# ---- 2. Read input ---------------------------------------------------------
if (!file.exists(opts$design)) stop("Design file not found: ", opts$design)
if (!file.exists(opts$counts)) stop("Counts file not found: ", opts$counts)

design <- read.csv(opts$design, check.names = FALSE, stringsAsFactors = FALSE)
counts_raw <- read.csv(opts$counts, check.names = FALSE, stringsAsFactors = FALSE)
gene_ids   <- as.character(counts_raw[[1]])          # first column = gene ID
if (anyDuplicated(gene_ids)) {
  warning("Duplicate gene IDs found; making them unique.")
  gene_ids <- make.unique(gene_ids)
}
counts <- counts_raw[, -1, drop = FALSE]
rownames(counts) <- gene_ids

if (!(opts$condition %in% colnames(design))) {
  stop("Column '", opts$condition, "' not found in design file. Columns: ",
       paste(colnames(design), collapse = ", "))
}

# Find which design column holds the names used in the count-file header
if (is.na(opts$samplecol)) {
  hits <- colnames(design)[sapply(design, function(x) all(as.character(x) %in% colnames(counts)))]
  if (length(hits) == 0) {
    stop("No design column matches the count-file column names.\n",
         "Count columns: ", paste(colnames(counts), collapse = ", "), "\n",
         "Use --samplecol to choose the design column.")
  }
  opts$samplecol <- hits[1]
}
if (!(opts$samplecol %in% colnames(design))) {
  stop("Column '", opts$samplecol, "' not found in design file.")
}
ids <- as.character(design[[opts$samplecol]])
missing_in_counts <- setdiff(ids, colnames(counts))
if (length(missing_in_counts) > 0) {
  stop("Samples in design but not in counts: ",
       paste(missing_in_counts, collapse = ", "))
}
cat("Sample IDs matched using design column: ", opts$samplecol, "\n", sep = "")

# Labels used in the output (prefer a "sample" column, e.g. NT1, NaP1)
labels <- if ("sample" %in% colnames(design)) as.character(design$sample) else ids

# Any other columns in the count file (e.g. gene name/symbol, description)
# are kept as annotation and written to the output next to the gene ID
annot_cols <- setdiff(colnames(counts), ids)
annot <- counts[, annot_cols, drop = FALSE]
if (length(annot_cols) > 0) {
  cat("Annotation columns kept: ", paste(annot_cols, collapse = ", "), "\n", sep = "")
}

counts <- counts[, ids, drop = FALSE]
colnames(counts) <- labels
counts <- round(as.matrix(counts))   # DESeq2 needs integers
mode(counts) <- "integer"
rownames(design) <- labels

# Two groups: A (reference) vs B
cond <- as.character(design[[opts$condition]])
lv   <- sort(unique(cond))
if (length(lv) != 2) {
  stop("Exactly 2 groups required in '", opts$condition, "', found ",
       length(lv), ": ", paste(lv, collapse = ", "))
}
if (!is.na(opts$ref)) {
  if (!(opts$ref %in% lv)) stop("--ref '", opts$ref, "' is not one of: ",
                                paste(lv, collapse = ", "))
  lv <- c(opts$ref, setdiff(lv, opts$ref))
}
design$deseq_group <- factor(cond, levels = lv)
groupA <- lv[1]
groupB <- lv[2]
cat("Comparison  : ", groupB, " vs ", groupA, " (A = ", groupA,
    ", B = ", groupB, ")\n", sep = "")
cat("Samples     : ", paste(table(design$deseq_group), names(table(design$deseq_group)),
                            collapse = ", "), "\n\n", sep = "")

# ---- 3. Filter low-count genes --------------------------------------------
total_genes <- nrow(counts)
keep        <- rowSums(counts) >= mincount
counts_f    <- counts[keep, , drop = FALSE]
n_pass_filter <- nrow(counts_f)
n_dropped     <- total_genes - n_pass_filter
if (n_pass_filter == 0) stop("No genes passed the min count filter.")

# ---- 4. DESeq2 -------------------------------------------------------------
dds <- DESeqDataSetFromMatrix(countData = counts_f, colData = design,
                              design = ~ deseq_group)
dds <- DESeq(dds)
res <- results(dds, contrast = c("deseq_group", groupB, groupA), alpha = pval)

norm_counts <- counts(dds, normalized = TRUE)
idxA <- which(design$deseq_group == groupA)
idxB <- which(design$deseq_group == groupB)

# ---- 5. Build output table -------------------------------------------------
out <- data.frame(
  gene            = rownames(res),
  annot[rownames(res), , drop = FALSE],
  baseMean        = res$baseMean,
  baseMeanA       = rowMeans(norm_counts[, idxA, drop = FALSE]),
  baseMeanB       = rowMeans(norm_counts[, idxB, drop = FALSE]),
  foldchange      = 2^res$log2FoldChange,
  log2foldchange  = res$log2FoldChange,
  pvalue          = res$pvalue,
  padj            = res$padj,
  stringsAsFactors = FALSE, check.names = FALSE
)
norm_df <- as.data.frame(norm_counts)
colnames(norm_df) <- paste0(colnames(norm_df), "_normalized")
out <- cbind(out, norm_df)
out <- out[order(out$padj, out$pvalue, na.last = TRUE), ]

write.csv(out, opts$output, row.names = FALSE)

# ---- 6. Summary statistics -------------------------------------------------
sig_p    <- !is.na(out$pvalue) & out$pvalue < pval
sig_padj <- !is.na(out$padj)   & out$padj   < pval
sig_both <- sig_p & sig_padj
up       <- sig_padj & out$log2foldchange > 0
down     <- sig_padj & out$log2foldchange < 0

cat("=== Summary ===\n")
cat(sprintf("Total genes in count file          : %d\n", total_genes))
cat(sprintf("Genes passed min count (>= %g)     : %d (%.1f%%)\n",
            mincount, n_pass_filter, 100 * n_pass_filter / total_genes))
cat(sprintf("Genes dropped (< %g total count)   : %d (%.1f%%)\n",
            mincount, n_dropped, 100 * n_dropped / total_genes))
cat("\n")
cat(sprintf("Genes with p-value < %g            : %d\n", pval, sum(sig_p)))
cat(sprintf("Genes with adj. p-value < %g       : %d\n", pval, sum(sig_padj)))
cat(sprintf("Genes passing both                 : %d\n", sum(sig_both)))
cat(sprintf("  Up in %s (padj, log2FC > 0)      : %d\n", groupB, sum(up)))
cat(sprintf("  Down in %s (padj, log2FC < 0)    : %d\n", groupB, sum(down)))
cat(sprintf("Genes with NA p-value (tested)     : %d\n", sum(is.na(out$pvalue))))
cat(sprintf("Genes with NA adj. p-value         : %d\n", sum(is.na(out$padj))))
cat(sprintf("\nResults written to: %s\n", opts$output))