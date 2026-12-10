
SRC = src
CSV = csv
PLOTS = plots

.PHONY: all directories download deseq2 enrichment plots clean

all: directories download deseq2 enrichment plots

# Create output directories
directories: $(CSV) $(PLOTS)

$(CSV) $(PLOTS):
	mkdir -p $@

# Download input files
download: $(CSV)/design.csv $(CSV)/gene_counts.csv

$(CSV)/design.csv: | $(CSV)
	curl -fsSL https://data.biostarhandbook.com/data/design.airway.2026.csv -o $@

$(CSV)/gene_counts.csv: | $(CSV)
	curl -fsSL https://data.biostarhandbook.com/data/gene_counts.airway.2026.csv -o $@

# Differential expression analysis
deseq2: $(CSV)/deseq2.csv

$(CSV)/deseq2.csv: $(CSV)/design.csv $(CSV)/gene_counts.csv $(SRC)/deseq2.R | $(CSV)
	Rscript $(SRC)/deseq2.R --design $(CSV)/design.csv --counts $(CSV)/gene_counts.csv --output $@

# Functional enrichment analysis
enrichment: $(CSV)/gprofiler.csv $(CSV)/gprofiler_up.csv $(CSV)/gprofiler_down.csv

# Enrichment of all significant DEGs
$(CSV)/gprofiler.csv: $(CSV)/deseq2.csv
	bio gprofiler -n name -c $< -d hsapiens -p padj -t 0.05 -o $@

# Split upregulated and downregulated genes
$(CSV)/up.csv $(CSV)/down.csv: $(CSV)/deseq2.csv $(SRC)/split_deg.R
	Rscript $(SRC)/split_deg.R

# Enrichment of upregulated genes
$(CSV)/gprofiler_up.csv: $(CSV)/up.csv
	bio gprofiler -n name -c $< -d hsapiens -p padj -t 0.05 -o $@

# Enrichment of downregulated genes
$(CSV)/gprofiler_down.csv: $(CSV)/down.csv
	bio gprofiler -n name -c $< -d hsapiens -p padj -t 0.05 -o $@

# Generate enrichment plots
plots: $(PLOTS)/enrichment.png $(PLOTS)/enrichment_updown.png

$(PLOTS)/enrichment.png: $(CSV)/gprofiler.csv $(SRC)/plot_enrichment.R | $(PLOTS)
	Rscript $(SRC)/plot_enrichment.R

$(PLOTS)/enrichment_updown.png: $(CSV)/gprofiler_up.csv $(CSV)/gprofiler_down.csv $(SRC)/plot_enrichment_updown.R | $(PLOTS)
	Rscript $(SRC)/plot_enrichment_updown.R

# Remove generated results
clean:
	rm -f $(CSV)/deseq2.csv
	rm -f $(CSV)/up.csv $(CSV)/down.csv
	rm -f $(CSV)/gprofiler.csv
	rm -f $(CSV)/gprofiler_up.csv $(CSV)/gprofiler_down.csv
	rm -f $(PLOTS)/enrichment.png
	rm -f $(PLOTS)/enrichment_updown.png
