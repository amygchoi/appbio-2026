# Week 14 Assignment

## Repository structure
```
week14/
├── Makefile
├── README.md
└── src/
    ├── deseq2.R
    ├── PCA.R
    └── heatmap.R
```

## `Makefile` Usage
Run the following command from the `week14/` directory of the repository:
```
make
```

This command automatically:
1. Downloads the sample design and gene count matrix.
2. Performs differential expression analysis using DESeq2.
3. Generates three PCA plots.
4. Generates two heatmaps.

Individual steps can also be executed using the following Makefile targets.

| Command | Description |
|---|---|
| `make` | Run the complete analysis workflow. |
| `make download` | Download the input data. |
| `make deseq2` | Perform differential expression analysis. |
| `make pca` | Generate three PCA plots. |
| `make heatmap` | Generate two heatmaps. |
| `make clean` | Remove generated analysis results and plots while retaining the input data. |


## Input Data

The following files are automatically downloaded from the Biostar Handbook.

| File | Description |
|---|---|
| `design.csv` | Sample metadata, including sample names and experimental groups. |
| `gene_counts.csv` | Raw gene count matrix and gene annotations. |

Data sources:

- https://data.biostarhandbook.com/data/design.mrsa.2026.csv
- https://data.biostarhandbook.com/data/gene_counts.mrsa.2026.csv

## Analysis Workflow

### 1. Differential Expression Analysis

The `src/deseq2.R` script performs differential expression analysis using DESeq2.

The analysis includes low-count filtering, normalization, dispersion estimation, and differential expression testing.

The results are saved to `deseq2.csv`, which contains gene annotations, normalized counts, mean expression values, fold changes, log2 fold changes, p-values, and adjusted p-values.

### 2. Principal Component Analysis (PCA)

The `src/PCA.R` script generates PCA plots using variance-stabilized expression values.

Three PCA plots are generated:

- **All genes PCA:** Uses the 500 most variable genes after low-count filtering, without differential expression filtering.
- **DEG PCA:** Uses up to 500 of the most variable genes with an adjusted p-value below 0.05.
- **Inverted DEG PCA:** Uses up to 500 of the most variable genes that do not satisfy the DEG selection criterion, including genes with missing adjusted p-values.

Samples are colored according to their experimental groups and labeled using the sample names in the design file.

PCA coordinates are also exported as CSV files for downstream analysis.

### 3. Heatmap Analysis

The `src/heatmap.R` script generates heatmaps using variance-stabilized expression values followed by gene-wise Z-score scaling.

Two heatmaps are generated:

- **All genes heatmap:** Displays the 50 most variable genes after low-count filtering.
- **DEG heatmap:** Displays up to 50 of the most variable differentially expressed genes.

Hierarchical clustering is applied to both genes and samples. Sample groups are displayed as column annotations.

Gene names are displayed when available, with gene IDs used as fallback labels.

## Analysis Parameters

| Parameter | Default |
|---|---|
| Minimum count | 10 |
| FDR cutoff | 0.05 |
| Absolute log2 fold change cutoff | 0 |
| PCA gene selection | Top 500 variable genes |
| Heatmap gene selection | Top 50 variable genes |
| Expression transformation | VST |
| Heatmap scaling | Row Z-score |
| Clustering distance | Euclidean |
| Clustering method | Complete linkage |


## Output Files

The workflow generates one differential expression result table, five PDF plots, and three PCA coordinate files.

### Differential Expression Results

| File | Description |
|---|---|
| `deseq2.csv` | Differential expression analysis results and normalized counts. |

### PCA Plots

| File | Description |
|---|---|
| `pca_all.pdf` | PCA without differential expression filtering. |
| `pca_deseq.pdf` | PCA of differentially expressed genes. |
| `pca_deseq_inv.pdf` | PCA of genes not satisfying the DEG selection criterion. |

### Heatmaps

| File | Description |
|---|---|
| `heatmap_all.pdf` | Heatmap of the top 50 variable genes. |
| `heatmap_deg.pdf` | Heatmap of the top 50 variable DEGs. |

### PCA Coordinates

| File | Description |
|---|---|
| `pca_all_coordinates.csv` | PCA coordinates without differential expression filtering. |
| `pca_deseq_coordinates.csv` | PCA coordinates of DEGs. |
| `pca_deseq_inv_coordinates.csv` | PCA coordinates of genes not satisfying the DEG selection criterion. |

## Command-line Usage

The R scripts can also be executed independently with custom parameters.

### PCA

```bash
# All genes
Rscript src/PCA.R -o pca_all.pdf

# Differentially expressed genes
Rscript src/PCA.R --deseq2 deseq2.csv --fdr 0.05 -o pca_deseq.pdf

# Genes not passing the DEG cutoff
Rscript src/PCA.R --deseq2 deseq2.csv --fdr 0.05 --invert -o pca_deseq_inv.pdf
```

### Heatmap

```bash
# Top 50 variable genes
Rscript src/heatmap.R --ntop 50 --show_genes -o heatmap_all.pdf

# Top 50 variable DEGs
Rscript src/heatmap.R --deseq2 deseq2.csv --fdr 0.05 --ntop 50 --show_genes -o heatmap_deg.pdf
```

### Common Options

| Option | Default | Description |
|---|---|---|
| `-d`, `--design_file` | design.csv | Sample design file |
| `-c`, `--count_file` | gene_counts.csv | Gene count matrix |
| `-s`, `--deseq2` | None | DESeq2 result file for gene selection |
| `-o`, `--output` | Script-specific | Output plot filename |
| `-m`, `--mincount` | 10 | Minimum read count threshold |
| `-f`, `--fdr` | 0.05 | Adjusted p-value cutoff |
| `-l`, `--lfc` | 0 | Minimum absolute log2 fold change |
| `-i`, `--invert` | FALSE | Invert DEG selection |
| `-t`, `--ntop` | 500 | Number of most variable genes (0 = all) |
| `--color_by` | group | Sample grouping column |
| `-w`, `--width` | 9 | Plot width in inches |
| `--height` | Script-specific | Plot height in inches |

### PCA-specific Options

| Option | Default | Description |
|---|---|---|
| `--pcx` | 1 | Principal component for the x-axis |
| `--pcy` | 2 | Principal component for the y-axis |
| `--ellipse` | FALSE | Draw 95% group ellipses |
| `--nudge` | 1 | Sample label offset when ggrepel is unavailable |

### Heatmap-specific Options

| Option | Default | Description |
|---|---|---|
| `--show_genes` | FALSE | Display gene names |
| `--no_col_cluster` | FALSE | Disable sample clustering |

For the full list of available options:

```bash
Rscript src/PCA.R --help
Rscript src/heatmap.R --help
```

## Notes

- The term "all genes" refers to analysis without differential expression filtering. Low-count filtering and variable gene selection are still applied.
- DEG selection is based on adjusted p-values rather than raw p-values.
- Genes are ranked by variance after VST, rather than by adjusted p-value or fold change, when selecting genes for PCA and heatmaps.
- DEG-based visualizations are intended to illustrate differential expression patterns rather than provide independent sample quality assessment.

## PCA Plots
![pca all](png/pca_all.png)
![pca deseq](png/pca_deseq.png)

Both PCA plots show clear separation between the NT and NaP groups. PC1 explains 92.3% of the variance in the all-genes PCA and 94.1% in the DEG PCA. NT3 shows greater within-group variation along PC2.

## Heatmap Plots

![heatmap all](png/heatmap_all.png)
![heatmap deg](png/heatmap_deg.png)

Both heatmaps show clear separation between the NT and NaP groups, with replicates clustering together. The top 50 variable genes and the top 50 variable DEGs exhibit highly similar expression patterns. Most selected genes show lower relative expression in NaP, while genes such as pfkB and pmtR show higher relative expression.