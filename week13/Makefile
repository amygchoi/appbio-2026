# Download the design file
curl -fsSL https://data.biostarhandbook.com/data/design.airway.2026.csv > design.csv

# Download the gene level count matrix
curl -fsSL https://data.biostarhandbook.com/data/gene_counts.airway.2026.csv > gene_counts.csv

# Download the transcript level count matrix
curl -fsSL https://data.biostarhandbook.com/data/transcript_counts.airway.2026.csv > transcript_counts.csv

# Create the src directory if it doesn't exist.
mkdir -p src

# Download the simulate_counts code.
curl -fsSL https://data.biostarhandbook.com/rscript/simulate_counts.2026.r > \
                                                             src/simulate_counts.r
# Show the parameters that may be used
Rscript src/simulate_counts.r

# Download the edger code.
curl -fsSL https://data.biostarhandbook.com/rscript/edger.2026.r > src/edger.r

# Download the deseq2 code.
curl -fsSL https://data.biostarhandbook.com/rscript/deseq2.2026.r > src/deseq2.r

# Run the differential expression.
Rscript src/edger.r -c simulated_counts.csv -d simulated_design.csv

Rscript src/deseq2.r -c simulated_counts.csv -d simulated_design.csv