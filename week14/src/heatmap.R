#!/usr/bin/env Rscript

# Gene expression heatmap using the same inputs and filters as PCA.R.
# Raw counts are recommended; --deseq2 supplies a gene list.
# Direct DESeq2 normalized input is retained for compatibility only:
# rounded normalized counts are not ideal input for VST.
# As in PCA.R, gene selection precedes VST and --invert includes NA padj.
# Rows are genes, columns are samples; colors represent row Z-scores.
# Examples:
#   Rscript heatmap.R
#   Rscript heatmap.R --deseq2 deseq2.csv --fdr 5 -o deg_heatmap.pdf
#   Rscript heatmap.R --deseq2 deseq2.csv --invert -o nondeg_heatmap.pdf

# Input sample design.
DESIGN_FILE = "design.csv"

# Input gene counts (raw counts, or a deseq2_analysis.R result).
COUNT_FILE = "gene_counts.csv"

# Optional DESeq2 result used as a gene list ("" = not used).
DESEQ2_FILE = ""

# Output PCA plot (.pdf or .png).
HEATMAP_PLOT = "heatmap.pdf"

# Keep genes with at least this many counts in the smallest group.
MIN_COUNT = 10

# Keep genes below this FDR / padj. Values above 1 are read as percent,
# so 5 means 0.05 (same convention as deseq2_analysis.R).
FDR_CUTOFF = 0.05

# Keep genes with at least this |log2 fold change| (0 = no fold-change filter).
LFC_CUTOFF = 0

# Keep genes that fail the cutoffs instead of those that pass.
INVERT = FALSE

# Number of most variable genes used for the PCA (0 = all genes).
NTOP = 500

# Design column used to color points.
COLOR_BY = "group"

# Show gene labels and cluster samples.
SHOW_GENES = FALSE
NO_COL_CLUSTER = FALSE

# Plot size in inches.
PLOT_WIDTH = 9
PLOT_HEIGHT = 10

# Install the optparse package automatically.
if(!require(optparse, quietly=T)){
  install.packages("optparse", repos="http://cran.us.r-project.org")
  library(optparse)
}

# Command line options.
option_list = list(

  make_option(c("-d", "--design_file"), action="store", default=DESIGN_FILE, dest="design_file", type="character",
              help="input sample design [%default]"),

  make_option(c("-c", "--count_file"), action="store", default=COUNT_FILE, dest="count_file", type="character",
              help="input gene counts, or a deseq2_analysis.R result [%default]"),

  make_option(c("-s", "--deseq2"), action="store", default=DESEQ2_FILE, dest="deseq2_file", type="character",
              help="DESeq2 result used as a gene list (padj / log2foldchange filter) [%default]"),

  make_option(c("-o", "--output"), action="store", default=HEATMAP_PLOT, dest="heatmap_plot", type="character",
              help="output heatmap [%default]"),

  make_option(c("-m", "--mincount"), action="store", default=MIN_COUNT, dest="min_count", type="integer",
              help="keep genes with at least this many counts in the smallest group [%default]"),

  make_option(c("-f", "--fdr"), action="store", default=FDR_CUTOFF, dest="fdr", type="double",
              help="keep genes with FDR/padj below this cutoff; values above 1 are percent [%default]"),

  make_option(c("-l", "--lfc"), action="store", default=LFC_CUTOFF, dest="lfc", type="double",
              help="keep genes with at least this |log2 fold change| [%default]"),

  make_option(c("-i", "--invert"), action="store_true", default=INVERT, dest="invert",
              help="keep genes that do not pass the cutoffs"),

  make_option(c("-t", "--ntop"), action="store", default=NTOP, dest="ntop", type="integer",
              help="number of most variable genes used in the heatmap, 0 = all [%default]"),

  make_option(c("--color_by"), action="store", default=COLOR_BY, dest="color_by", type="character",
              help="design column used to color points [%default]"),

  make_option(c("--show_genes"), action="store_true", default=SHOW_GENES,
              help="show gene IDs on the heatmap"),

  make_option(c("--no_col_cluster"), action="store_true", default=NO_COL_CLUSTER,
              help="keep samples in design file order"),

  make_option(c("-w", "--width"), action="store", default=PLOT_WIDTH, dest="plot_width", type="double",
              help="plot width in inches [%default]"),

  make_option(c("--height"), action="store", default=PLOT_HEIGHT, dest="plot_height", type="double",
              help="plot height in inches [%default]")
)

# Parse the options.
opt = parse_args(OptionParser(option_list=option_list))

# Set the values from the options.
design_file = opt$design_file
count_file = opt$count_file
deseq2_file = opt$deseq2_file
heatmap_plot = opt$heatmap_plot
min_count = opt$min_count
fdr = opt$fdr
lfc = opt$lfc
invert = opt$invert
ntop = opt$ntop
color_by = opt$color_by
show_genes = opt$show_genes
no_col_cluster = opt$no_col_cluster
plot_width = opt$plot_width
plot_height = opt$plot_height

# 5 means 5 percent, like in deseq2_analysis.R.
if (fdr > 1) fdr = fdr / 100
if (fdr <= 0 || fdr > 1) stop("--fdr must be between 0 and 1 (or percent)")
if (ntop < 0 || min_count < 0 || lfc < 0) stop("Cutoffs must be nonnegative")

cat("=== Heatmap analysis ===\n")
cat("Design file : ", design_file, "\n", sep = "")
cat("Counts file : ", count_file, "\n", sep = "")
cat("Output file : ", heatmap_plot, "\n", sep = "")
cat("Min count   : ", min_count, "\n", sep = "")
cat("DESeq2 file : ", if (nzchar(deseq2_file)) deseq2_file else "Not specified", "\n", sep = "")
cat("FDR cut     : ", fdr, " (if available)\n", sep = "")
cat("|log2FC| cut: ", lfc, "\n", sep = "")
cat("Invert      : ", invert, "\n", sep = "")
cat("Top genes   : ", if (ntop == 0) "All" else ntop, "\n", sep = "")
cat("Color by    : ", color_by, "\n\n", sep = "")

suppressPackageStartupMessages({
  library(DESeq2)
  library(pheatmap)
})


# Read a csv table.
read_table <- function(path) {
  if (!file.exists(path)) stop("File not found: ", path)
  read.csv(path, strip.white = TRUE, check.names = FALSE, stringsAsFactors = FALSE)
}

# Column of a table by name, ignoring case. NULL when absent.
find_col <- function(tbl, name) {
  j <- match(tolower(name), tolower(names(tbl)))
  if (is.na(j)) NULL else names(tbl)[j]
}

# TRUE for a table made by deseq2_analysis.R.
is_deseq2 <- function(tbl) {
  !is.null(find_col(tbl, "padj")) && !is.null(find_col(tbl, "log2foldchange"))
}

# Rows passing the FDR / padj and fold-change cutoffs. --invert flips them.
# A table without an FDR or padj column is left unchanged.
filter_genes <- function(tbl, fdr, lfc, invert, label) {
  fdr_col <- find_col(tbl, "FDR")
  if (is.null(fdr_col)) fdr_col <- find_col(tbl, "padj")
  if (is.null(fdr_col)) return(tbl)
  values <- suppressWarnings(as.numeric(tbl[[fdr_col]]))
  pass <- !is.na(values) & values < fdr
  lfc_col <- find_col(tbl, "log2foldchange")
  if (lfc > 0 && !is.null(lfc_col)) {
    fc <- suppressWarnings(as.numeric(tbl[[lfc_col]]))
    pass <- pass & !is.na(fc) & abs(fc) >= lfc
  }
  keep <- if (invert) !pass else pass
  rule <- paste0(fdr_col, " < ", fdr, if (lfc > 0 && !is.null(lfc_col)) paste0(" and |log2FC| >= ", lfc) else "")
  cat(sprintf("%s: genes %s %s: %d of %d\n", label,
              if (invert) "not passing" else "passing", rule, sum(keep), nrow(tbl)))
  if (!any(keep)) stop("No genes left after the ", label, " filter")
  tbl[keep, , drop = FALSE]
}

# Integer matrix for the samples in the design. Rows are genes.
read_matrix <- function(tbl, design) {
  samples <- design$sample
  if (is_deseq2(tbl)) {
    cat("Sample IDs matched using normalized sample columns\n")
    cols <- paste0(samples, "_normalized")
    if (!all(cols %in% names(tbl))) {
      stop("DESeq2 table is missing: ", paste(setdiff(cols, names(tbl)), collapse = ", "))
    }
  } else {
    cols <- samples
    if (all(cols %in% names(tbl))) cat("Sample IDs matched using design column: sample\n")
    if (!all(cols %in% names(tbl))) {
      # Try the other design columns (e.g. srr) against the count headers.
      hit <- names(design)[sapply(design, function(x) all(as.character(x) %in% names(tbl)))]
      if (length(hit) == 0) {
        stop("Count file is missing samples: ", paste(setdiff(cols, names(tbl)), collapse = ", "))
      }
      cat("Sample IDs matched using design column: ", hit[1], "\n", sep = "")
      cols <- as.character(design[[hit[1]]])
    }
  }
  mat <- as.matrix(tbl[, cols, drop = FALSE])
  mode(mat) <- "numeric"
  mat <- round(mat)
  storage.mode(mat) <- "integer"
  colnames(mat) <- samples
  rownames(mat) <- make.unique(as.character(tbl[[1]]))
  mat
}

# Drop genes that do not reach min_count in the smallest group.
filter_counts <- function(mat, design, min_count) {
  n <- min(table(design$group))
  keep <- rowSums(mat >= min_count) >= n
  cat("Smallest group: ", n, " samples\n", sep = "")
  mat[keep, , drop = FALSE]
}

# Variance-stabilized counts. The transform ignores sample groups.
# vst() subsamples 1000 genes; fewer rows use the direct transform.
# Normalized counts (DESeq2 result as input) get size factors of 1.
vst_matrix <- function(mat, design, normalized) {
  coldata <- data.frame(row.names = design$sample)
  coldata$group <- factor(design$group, levels = unique(design$group))
  dds <- DESeqDataSetFromMatrix(mat, coldata, design = ~1)
  if (normalized) {
    cat("Counts are already normalized; size factors fixed at 1\n")
    sizeFactors(dds) <- rep(1, ncol(dds))
  }
  if (nrow(dds) < 1000) {
    cat("Fewer than 1000 genes; using varianceStabilizingTransformation\n")
    varianceStabilizingTransformation(dds, blind = TRUE)
  } else {
    vst(dds, blind = TRUE)
  }
}

# Select variable genes before row scaling.
select_genes <- function(vsd, ntop) {
  m <- assay(vsd)
  v <- apply(m, 1, var)
  keep <- is.finite(v) & v > 0
  m <- m[keep, , drop = FALSE]
  v <- v[keep]
  if (nrow(m) < 2) stop("Fewer than 2 variable genes left for heatmap")
  if (ntop > 0 && ntop < nrow(m)) {
    m <- m[order(v, decreasing = TRUE)[seq_len(ntop)], , drop = FALSE]
  }
  m
}

# Colors per level of the column used for coloring.
make_palette <- function(design, color_by) {
  vals <- as.character(design[[color_by]])
  lv <- unique(vals)
  if (color_by == "group" && "color" %in% names(design)) {
    cols <- design$color[match(lv, vals)]
    if (!anyNA(cols) && !any(cols == "")) return(setNames(cols, lv))
  }
  setNames(grDevices::hcl.colors(length(lv), "Dark 3"), lv)
}

design <- read_table(design_file)
if (!all(c("sample", "group") %in% names(design))) {
  stop("Design file must have sample and group columns")
}
if (!color_by %in% names(design)) stop("Design file has no column: ", color_by)
if (nrow(design) < 2) stop("Heatmap needs at least 2 samples")
cat("Samples     : ", paste(table(design$group), names(table(design$group)), collapse = ", "), "\n", sep = "")

tbl <- read_table(count_file)
normalized <- is_deseq2(tbl)
cat("Input type  : ", if (normalized) "DESeq2 normalized counts" else "Raw counts", "\n", sep = "")
total_genes <- nrow(tbl)
if (nrow(tbl) == 0) stop("The count data has no rows")

# Filter by the cutoffs in the count file itself, if it has an FDR/padj column.
tbl <- filter_genes(tbl, fdr, lfc, invert, "count file")

# Filter by a separate DESeq2 result used as a gene list.
if (nzchar(deseq2_file)) {
  cat("Loading DESeq2 gene list from:", deseq2_file, "\n")
  de <- read_table(deseq2_file)
  if (!is_deseq2(de)) stop("--deseq2 file needs padj and log2foldchange columns")
  de <- filter_genes(de, fdr, lfc, invert, "DESeq2 result")
  keep <- as.character(tbl[[1]]) %in% as.character(de[[1]])
  cat("Genes in both tables:", sum(keep), "of", nrow(tbl), "\n")
  if (!any(keep)) stop("No gene IDs in common between the count file and the DESeq2 result")
  tbl <- tbl[keep, , drop = FALSE]
}

mat <- read_matrix(tbl, design)
genes_before_min <- nrow(mat)

# Keep gene IDs for analysis; use gene names only as display labels.
gene_labels <- as.character(tbl[[1]])
name_col <- find_col(tbl, "name")
if (!is.null(name_col)) {
  symbols <- trimws(as.character(tbl[[name_col]]))
  valid <- !is.na(symbols) & nzchar(symbols)
  gene_labels[valid] <- symbols[valid]
}
names(gene_labels) <- rownames(mat)

cat("Filtering low-count genes\n")
mat <- filter_counts(mat, design, min_count)
if (nrow(mat) < 3) stop("Fewer than 3 genes passed the filters")

cat("Applying variance stabilizing transformation\n")
vsd <- vst_matrix(mat, design, normalized)

hm <- select_genes(vsd, ntop)
annotation <- data.frame(value = factor(design[[color_by]]), row.names = design$sample)
names(annotation) <- color_by
annotation_colors <- setNames(list(make_palette(design, color_by)), color_by)

cat("Drawing row Z-score heatmap\n")
dir.create(dirname(heatmap_plot), showWarnings = FALSE, recursive = TRUE)
pheatmap(hm, scale = "row", cluster_rows = TRUE,
         cluster_cols = !no_col_cluster,
         clustering_distance_rows = "euclidean",
         clustering_distance_cols = "euclidean",
         clustering_method = "complete",
         annotation_col = annotation, annotation_colors = annotation_colors,
         color = colorRampPalette(c("#2166AC", "#F7F7F7", "#B2182B"))(100),
         show_rownames = show_genes, labels_row = unname(gene_labels[rownames(hm)]),
         border_color = NA,
         main = sprintf("Heatmap: %d genes (row Z-score)", nrow(hm)),
         filename = heatmap_plot, width = plot_width, height = plot_height)

cat("\n=== Summary ===\n")
cat(sprintf("Total genes in count file          : %d\n", total_genes))
cat(sprintf("Genes after FDR / gene-list filter : %d\n", genes_before_min))
cat(sprintf("Genes excluded by gene-list filter : %d\n", total_genes - genes_before_min))
cat(sprintf("Genes passed min count             : %d (%.1f%%)\n", nrow(mat), 100 * nrow(mat) / genes_before_min))
cat(sprintf("Genes dropped by min count         : %d (%.1f%%)\n", genes_before_min - nrow(mat), 100 * (genes_before_min - nrow(mat)) / genes_before_min))
cat(sprintf("Genes used in heatmap              : %d\n", nrow(hm)))
cat(sprintf("Samples used in heatmap            : %d\n", ncol(hm)))
cat(sprintf("Row scaling                        : Z-score\n"))
cat(sprintf("Column clustering                  : %s\n", !no_col_cluster))
cat(sprintf("\nHeatmap written to: %s\n", heatmap_plot))
