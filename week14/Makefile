SRC = src

.PHONY: all download deseq2 pca heatmap clean

all: download deseq2 pca heatmap

# Download input files
download: design.csv gene_counts.csv

design.csv:
	curl -fsSL https://data.biostarhandbook.com/data/design.mrsa.2026.csv > $@

gene_counts.csv:
	curl -fsSL https://data.biostarhandbook.com/data/gene_counts.mrsa.2026.csv > $@

# Differential expression analysis
deseq2: deseq2.csv

deseq2.csv: design.csv gene_counts.csv $(SRC)/deseq2.R
	Rscript $(SRC)/deseq2.R --design design.csv --counts gene_counts.csv --output $@

# PCA plots
pca: pca_all.pdf pca_deseq.pdf pca_deseq_inv.pdf

pca_all.pdf: design.csv gene_counts.csv $(SRC)/PCA.R
	Rscript $(SRC)/PCA.R -o $@

pca_deseq.pdf: design.csv gene_counts.csv deseq2.csv $(SRC)/PCA.R
	Rscript $(SRC)/PCA.R --deseq2 deseq2.csv --fdr 0.05 -o $@

pca_deseq_inv.pdf: design.csv gene_counts.csv deseq2.csv $(SRC)/PCA.R
	Rscript $(SRC)/PCA.R --deseq2 deseq2.csv --fdr 0.05 --invert -o $@

# Heatmaps
heatmap: heatmap_all.pdf heatmap_deg.pdf

heatmap_all.pdf: design.csv gene_counts.csv $(SRC)/heatmap.R
	Rscript $(SRC)/heatmap.R --ntop 50 --show_genes -o $@

heatmap_deg.pdf: design.csv gene_counts.csv deseq2.csv $(SRC)/heatmap.R
	Rscript $(SRC)/heatmap.R --deseq2 deseq2.csv --fdr 0.05 --ntop 50 --show_genes -o $@

# Remove generated results
clean:
	rm -f deseq2.csv
	rm -f pca_*.pdf pca_*_coordinates.csv
	rm -f heatmap_*.pdf