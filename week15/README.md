# Week 15 Assignment

## Overview

The goal of this project is to identify differentially expressed genes (DEGs) in the airway RNA-seq dataset and investigate their biological functions through functional enrichment analysis.DESeq2 was used for differential expression analysis, and `g:Profiler` was used for over-representation analysis (ORA).

## `Makefile` Usage

All analysis scripts are stored in the `src/` directory, and the workflow is automated using a Makefile.


To run the entire analysis:

```bash
make
```

To remove generated results:

```bash
make clean
```


This command automatically:

1. Creates the `csv/` and `plots/` directories.
2. Downloads the sample design and gene count matrix.
3. Performs differential expression analysis using DESeq2.
4. Separates significant DEGs into upregulated and downregulated gene sets.
5. Performs functional enrichment analysis using g:Profiler for all significant DEGs, upregulated genes, and downregulated genes separately.
6. Generates a bar plot showing the top 10 enriched GO Biological Process terms.
7. Generates a diverging bar plot comparing the enriched biological processes of upregulated and downregulated genes.

Individual steps can also be executed using the following Makefile targets.

| Command | Description |
|---|---|
| `make` | Run the complete analysis workflow. |
| `make directories` | Create the output directories (`csv/` and `plots/`). |
| `make download` | Download the sample design and gene count matrix. |
| `make deseq2` | Perform differential expression analysis using DESeq2. |
| `make enrichment` | Separate significant DEGs and perform three functional enrichment analyses using g:Profiler. |
| `make plots` | Generate the overall enrichment bar plot and the up/downregulated gene enrichment plot. |
| `make clean` | Remove generated analysis results and plots while retaining the input data. |

All CSV files are stored in the `csv/` directory, and all generated plots are saved in the `plots/` directory.


### Output Files

| File | Description |
|---|---|
| `csv/deseq2.csv` | Differential expression results |
| `csv/up.csv` | Significant upregulated genes |
| `csv/down.csv` | Significant downregulated genes |
| `csv/gprofiler.csv` | Enrichment results for all DEGs |
| `csv/gprofiler_up.csv` | Enrichment results for upregulated genes |
| `csv/gprofiler_down.csv` | Enrichment results for downregulated genes |
| `plots/enrichment.png` | Overall enrichment bar plot |
| `plots/enrichment_updown.png` | Diverging enrichment bar plot |


## Methods

### 1. Differential Expression Analysis

Differential expression analysis was performed using DESeq2 to compare the dexamethasone-treated (Dex) and control (Ctrl) groups. Genes with a total read count below 10 were excluded from the analysis. Genes with an adjusted p-value below 0.05 were considered significantly differentially expressed.

Significant DEGs were classified into two groups based on their log2 fold change:

- Upregulated genes: log2 fold change > 0
- Downregulated genes: log2 fold change < 0

### 2. Functional Enrichment Analysis

Functional enrichment analysis was performed using g:Profiler with human (*Homo sapiens*) gene names.

Three separate over-representation analyses were performed using:

- All significant DEGs
- Upregulated genes
- Downregulated genes

The analysis focused on Gene Ontology Biological Process (GO:BP) terms.

### 3. Visualization

Enrichment results were visualized using ggplot2 in R.

Two types of bar plots were generated:

- A bar plot showing the top 10 enriched biological processes among all significant DEGs.
- A diverging bar plot showing the top 10 enriched biological processes for upregulated and downregulated genes separately.

The bar lengths represent the negative log10-transformed adjusted p-values. In the diverging bar plot, upregulated gene enrichment is displayed on the right and downregulated gene enrichment on the left.

## Results

### Differential Expression

A total of 18,985 genes were included in the DESeq2 output. Among these genes, 1,194 were identified as significantly differentially expressed.

| Category | Number of genes |
|---|---:|
| Total genes | 18,985 |
| Significant DEGs | 1,194 |
| Upregulated genes | 739 |
| Downregulated genes | 455 |

### Functional Enrichment

![Functional enrichment analysis](png/enrichment.png)

The enrichment analysis of all significant DEGs identified several highly significant biological processes, including:

- Anatomical structure development
- Developmental process
- Anatomical structure morphogenesis
- Multicellular organism development
- System development

These results suggest that dexamethasone treatment affects genes associated with developmental processes and biological regulation.


### Upregulated and Downregulated Gene Enrichment

![Upregulated and downregulated gene enrichment](png/enrichment_updown.png)

Separate enrichment analyses were performed to investigate the biological processes associated with upregulated and downregulated genes.

The diverging bar plot allows a comparison of enriched biological processes between the two gene sets.

