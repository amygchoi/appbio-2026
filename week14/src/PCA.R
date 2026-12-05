#!/usr/bin/env Rscript

# PCA of samples from RNA-seq counts (improved version of pca.r).
#
# Works with three kinds of input:
#
#   1. Raw gene counts (gene_counts.csv). Genes are variance-stabilized
#      (VST) from the raw counts. Do not pre-normalize.
#
#   2. Raw gene counts + the DESeq2 result from deseq2.R
#      (--deseq2 deseq2.csv). The DESeq2 table is used only as a gene list:
#      genes with padj below --fdr (and |log2foldchange| >= --lfc) are kept,
#      or the rest with --invert. VST still starts from the raw counts,
#      which is the statistically cleanest way to do a PCA of DE genes.
#
#   3. The DESeq2 result itself as the count file (--count_file deseq2.csv).
#      It is detected by its padj / log2foldchange columns. Only normalized
#      counts are stored there, so the "<sample>_normalized" columns are
#      rounded and VST is run with size factors fixed at 1.
#
# A count file with an FDR or padj column (case-insensitive) is filtered
# the same way. The first column of any table is the gene ID.
#
# Genes are kept when they have at least MIN_COUNT reads in as many
# samples as the smallest group. Fewer than 1000 genes use
# varianceStabilizingTransformation() instead of vst(). The transform is
# blind to the design. After VST, gene variances are comparable, so the PCA
# is unscaled and uses the NTOP most variable genes (as plotPCA does).
# Point color is a column from the design file. If the design has a
# "color" column and points are colored by "group", those colors are used.
#
# Design file: needs "sample" and "group" columns. If the sample names
# in the count file match another design column (e.g. srr), that column is
# detected automatically and "sample" is used for the labels.
#
# Examples:
#   Rscript pca.R
#   Rscript pca.R --deseq2 deseq2.csv --fdr 5 -o pca_de.pdf
#   Rscript pca.R --count_file deseq2.csv --fdr 5 -o pca_de_norm.pdf
#   Rscript pca.R --deseq2 deseq2.csv --invert -o pca_not_de.pdf

# Input sample design.
DESIGN_FILE = "design.csv"

# Input gene counts (raw counts, or a deseq2.R result).
COUNT_FILE = "gene_counts.csv"

# Optional DESeq2 result used as a gene list ("" = not used).
DESEQ2_FILE = ""

# Output PCA plot (.pdf or .png).
PCA_PLOT = "pca.pdf"

# Keep genes with at least this many counts in the smallest group.
MIN_COUNT = 10

# Keep genes below this FDR / padj. Values above 1 are read as percent,
# so 5 means 0.05 (same convention as deseq2.R).
FDR_CUTOFF = 0.05

# Keep genes with at least this |log2 fold change| (0 = no fold-change filter).
LFC_CUTOFF = 0

# Keep genes that fail the cutoffs instead of those that pass.
INVERT = FALSE

# Number of most variable genes used for the PCA (0 = all genes).
NTOP = 500

# Design column used to color points.
COLOR_BY = "group"

# Principal components on the x and y axes.
PCX = 1
PCY = 2

# Draw 95% ellipses around groups with at least 3 samples.
ELLIPSE = FALSE

# Label offset in PC units; only used when the ggrepel package is missing.
NUDGE_Y = 1

# Plot size in inches.
PLOT_WIDTH = 9
PLOT_HEIGHT = 6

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
              help="input gene counts, or a deseq2.R result [%default]"),

  make_option(c("-s", "--deseq2"), action="store", default=DESEQ2_FILE, dest="deseq2_file", type="character",
              help="DESeq2 result used as a gene list (padj / log2foldchange filter) [%default]"),

  make_option(c("-o", "--output"), action="store", default=PCA_PLOT, dest="pca_plot", type="character",
              help="output PCA plot [%default]"),

  make_option(c("-m", "--mincount"), action="store", default=MIN_COUNT, dest="min_count", type="integer",
              help="keep genes with at least this many counts in the smallest group [%default]"),

  make_option(c("-f", "--fdr"), action="store", default=FDR_CUTOFF, dest="fdr", type="double",
              help="keep genes with FDR/padj below this cutoff; values above 1 are percent [%default]"),

  make_option(c("-l", "--lfc"), action="store", default=LFC_CUTOFF, dest="lfc", type="double",
              help="keep genes with at least this |log2 fold change| [%default]"),

  make_option(c("-i", "--invert"), action="store_true", default=INVERT, dest="invert",
              help="keep genes that do not pass the cutoffs"),

  make_option(c("-t", "--ntop"), action="store", default=NTOP, dest="ntop", type="integer",
              help="number of most variable genes used in the PCA, 0 = all [%default]"),

  make_option(c("--color_by"), action="store", default=COLOR_BY, dest="color_by", type="character",
              help="design column used to color points [%default]"),

  make_option(c("--pcx"), action="store", default=PCX, dest="pcx", type="integer",
              help="principal component on the x axis [%default]"),

  make_option(c("--pcy"), action="store", default=PCY, dest="pcy", type="integer",
              help="principal component on the y axis [%default]"),

  make_option(c("-e", "--ellipse"), action="store_true", default=ELLIPSE, dest="ellipse",
              help="draw 95% ellipses around groups with at least 3 samples"),

  make_option(c("-n", "--nudge"), action="store", default=NUDGE_Y, dest="nudge_y", type="double",
              help="label offset in PC units when ggrepel is not installed [%default]"),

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
pca_plot = opt$pca_plot
min_count = opt$min_count
fdr = opt$fdr
lfc = opt$lfc
invert = opt$invert
ntop = opt$ntop
color_by = opt$color_by
pcx = opt$pcx
pcy = opt$pcy
ellipse = opt$ellipse
nudge_y = opt$nudge_y
plot_width = opt$plot_width
plot_height = opt$plot_height

# 5 means 5 percent, like in deseq2.R.
if (fdr > 1) fdr = fdr / 100
if (fdr <= 0) stop("--fdr must be positive")

cat("=== PCA analysis ===\n")
cat("Design file : ", design_file, "\n", sep = "")
cat("Counts file : ", count_file, "\n", sep = "")
cat("Output file : ", pca_plot, "\n", sep = "")
cat("Min count   : ", min_count, "\n", sep = "")
cat("DESeq2 file : ", if (nzchar(deseq2_file)) deseq2_file else "Not specified", "\n", sep = "")
cat("FDR cut     : ", fdr, " (if available)\n", sep = "")
cat("|log2FC| cut: ", lfc, "\n", sep = "")
cat("Invert      : ", invert, "\n", sep = "")
cat("Top genes   : ", if (ntop == 0) "All" else ntop, "\n", sep = "")
cat("Color by    : ", color_by, "\n\n", sep = "")

suppressPackageStartupMessages({
  library(DESeq2)
  library(ggplot2)
})
have_repel = requireNamespace("ggrepel", quietly = TRUE)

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

# TRUE for a table made by deseq2.R.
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

# PCA of the most variable genes. Unscaled, as plotPCA does.
run_pca <- function(vsd, ntop) {
  m <- assay(vsd)
  v <- apply(m, 1, var)
  m <- m[!is.na(v) & v > 0, , drop = FALSE]
  v <- v[!is.na(v) & v > 0]
  if (nrow(m) < 3) stop("Fewer than 3 variable genes left for the PCA")
  if (ntop > 0 && ntop < nrow(m)) m <- m[order(v, decreasing = TRUE)[seq_len(ntop)], , drop = FALSE]
  pc <- prcomp(t(m), center = TRUE, scale. = FALSE)
  list(pc = pc, percent = 100 * pc$sdev^2 / sum(pc$sdev^2), genes = nrow(m))
}

# Colors per level of the column used for coloring.
make_palette <- function(design, color_by) {
  vals <- as.character(design[[color_by]])
  lv <- unique(vals)
  if (color_by == "group" && "color" %in% names(design)) {
    cols <- design$color[match(lv, vals)]
    if (!anyNA(cols) && !any(cols == "")) return(setNames(cols, lv))
  }
  setNames(scales::hue_pal()(length(lv)), lv)
}

# PCA figure with sample labels and the variance explained on the axes.
plot_pca <- function(res, design, color_by, pcx, pcy, ellipse, nudge_y, use_repel) {
  pal <- make_palette(design, color_by)
  scores <- res$pc$x
  pd <- data.frame(x = scores[, pcx], y = scores[, pcy], sample = design$sample,
                   color = factor(as.character(design[[color_by]]), levels = names(pal)))
  p <- ggplot(pd, aes(x, y, fill = color, color = color)) +
    geom_point(size = 4, shape = 21, color = "black", stroke = 0.4) +
    scale_fill_manual(values = pal) +
    scale_color_manual(values = pal) +
    coord_fixed() +
    labs(x = sprintf("PC%d: %.1f%% variance", pcx, res$percent[pcx]),
         y = sprintf("PC%d: %.1f%% variance", pcy, res$percent[pcy]),
         color = color_by, fill = color_by,
         title = paste0("PCA: ", color_by),
         subtitle = sprintf("%d most variable genes, VST", res$genes)) +
    theme_bw() +
    theme(panel.grid.minor = element_blank())
  if (ellipse) {
    big <- names(which(table(pd$color) >= 3))
    if (length(big) > 0) {
      p <- p + stat_ellipse(data = pd[pd$color %in% big, ], type = "t", level = 0.95,
                            linetype = "dashed", show.legend = FALSE)
    } else {
      cat("Ellipses skipped: need at least 3 samples per group\n")
    }
  }
  if (use_repel) {
    p + ggrepel::geom_text_repel(aes(label = sample), color = "black", size = 3, show.legend = FALSE)
  } else {
    p + geom_text(aes(label = sample), color = "black", size = 2.5,
                  position = position_nudge(y = nudge_y), show.legend = FALSE)
  }
}

design <- read_table(design_file)
if (!all(c("sample", "group") %in% names(design))) {
  stop("Design file must have sample and group columns")
}
if (!color_by %in% names(design)) stop("Design file has no column: ", color_by)
if (nrow(design) < 3) stop("PCA needs at least 3 samples")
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

cat("Filtering low-count genes\n")
mat <- filter_counts(mat, design, min_count)
if (nrow(mat) < 3) stop("Fewer than 3 genes passed the filters")

cat("Applying variance stabilizing transformation\n")
vsd <- vst_matrix(mat, design, normalized)

res <- run_pca(vsd, ntop)
npc <- ncol(res$pc$x)
if (pcx == pcy || pcx < 1 || pcy < 1 || pcx > npc || pcy > npc) {
  stop("--pcx and --pcy must differ and be between 1 and ", npc)
}


dir.create(dirname(pca_plot), showWarnings = FALSE, recursive = TRUE)
ggsave(pca_plot, plot_pca(res, design, color_by, pcx, pcy, ellipse, nudge_y, have_repel),
       width = plot_width, height = plot_height)

# PC scores for reuse in other plots.
coord_file <- paste0(sub("\\.[^.]*$", "", pca_plot), "_coordinates.csv")
scores <- data.frame(sample = design$sample, group = design$group,
                     res$pc$x[, seq_len(min(npc, 10)), drop = FALSE], check.names = FALSE)
write.csv(scores, coord_file, row.names = FALSE)
cat("\n=== Summary ===\n")
cat(sprintf("Total genes in count file          : %d\n", total_genes))
cat(sprintf("Genes after FDR / gene-list filter : %d\n", genes_before_min))
cat(sprintf("Genes excluded by gene-list filter : %d\n", total_genes - genes_before_min))
cat(sprintf("Genes passed min count             : %d (%.1f%%)\n", nrow(mat), 100 * nrow(mat) / genes_before_min))
cat(sprintf("Genes dropped by min count         : %d (%.1f%%)\n", genes_before_min - nrow(mat), 100 * (genes_before_min - nrow(mat)) / genes_before_min))
cat(sprintf("Genes used in PCA                  : %d\n", res$genes))
cat("\n")
for (k in sort(unique(c(seq_len(min(npc, 5)), pcx, pcy)))) {
  cat(sprintf("%-35s: %.1f%%\n", paste0("PC", k, " explained variance"), res$percent[k]))
}
cat(sprintf("\nPCA plot written to: %s\n", pca_plot))
cat(sprintf("Coordinates written to: %s\n", coord_file))
