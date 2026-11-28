# Week 13 Assignment

## TP, FP, TN, and FN
R script: [1_count_results.R](https://github.com/amygchoi/appbio-2026/tree/main/week13/src/1_count_results.R)

The differential expression results from edgeR and DESeq2 were compared with the known state of each simulated gene using an FDR threshold of 0.05.
- TP: `Changed` genes with FDR < 0.05.
- FP: `Unchanged` genes with FDR < 0.05.
- TN: `Unchanged` genes with FDR ≥ 0.05.
- FN: `Changed` genes with FDR ≥ 0.05.

```
  Metric edgeR DESeq2
1     TP    66     70
2     FP     2     12
3     TN  9800   9790
4     FN   132    128
```

## Investigation of FP and FN in edgeR
R script: [2_inspect_errors_edgeR.R](https://github.com/amygchoi/appbio-2026/tree/main/week13/src/2_inspect_errors_edgeR.R)

To understand why edgeR misclassified some genes, I examined the simulated counts and differential expression results of false positive and false negative genes.

### FP genes
```
# A tibble: 2 × 3
  id        status       FDR
  <chr>     <chr>      <dbl>
1 GENE-5376 unchanged 0.0450
2 GENE-8127 unchanged 0.0228
```
```
# A tibble: 2 × 9
  id        status    filter    A1    A2    A3    B1    B2    B3
  <chr>     <chr>     <chr>  <dbl> <dbl> <dbl> <dbl> <dbl> <dbl>
1 GENE-5376 unchanged pass      88    79    55   240   152   160
2 GENE-8127 unchanged pass     130   443   176  1455  1368  2292
```

### FN genes
```
# A tibble: 132 × 3
   id       status      FDR
   <chr>    <chr>     <dbl>
 1 GENE-34  changed  0.774 
 2 GENE-71  changed NA     
 3 GENE-120 changed NA     
 4 GENE-248 changed  0.343 
 5 GENE-407 changed NA     
 6 GENE-434 changed  0.532 
 7 GENE-582 changed  0.0686
 8 GENE-627 changed  0.227 
 9 GENE-648 changed  0.996 
10 GENE-677 changed NA
```
```
# A tibble: 132 × 9
   id       status  filter    A1    A2    A3    B1    B2    B3
   <chr>    <chr>   <chr>  <dbl> <dbl> <dbl> <dbl> <dbl> <dbl>
 1 GENE-34  changed pass     846   968   601   832   903  1929
 2 GENE-71  changed fail       0     0     0     1     0     0
 3 GENE-120 changed pass       4     3     3     2     0     2
 4 GENE-248 changed pass      39    46    52     9    16    32
 5 GENE-407 changed fail       1     0     0     1     0     0
 6 GENE-434 changed pass     183    39    61    25    46    38
 7 GENE-582 changed pass     125   145   213    80    48    69
 8 GENE-627 changed pass      11    20    11     5     6     6
 9 GENE-648 changed pass      46    56    51    51    45    58
10 GENE-677 changed fail       0     0     0     2     1     3
```

### Analysis of selected FP and FN genes
Two FP genes (GENE-5376 and GENE-8127) and two FN genes (GENE-248 and GENE-582) were selected for further investigation.

```
# A tibble: 4 × 6
  id        baseMeanA baseMeanB log2FC   PValue    FDR
  <chr>         <dbl>     <dbl>  <dbl>    <dbl>  <dbl>
1 GENE-8127     249.     1708.    2.78 0.000618 0.0228
2 GENE-5376      73.8     184.    1.32 0.00137  0.0450
3 GENE-582      161.       65.8  -1.28 0.00221  0.0686
4 GENE-248       45.6      19    -1.25 0.0188   0.343 
```
1. Although GENE-8127 was designated as unchanged in the simulation, its observed expression was higher in group B than in group A. The large observed difference resulted in a significant FDR, causing edgeR to classify this gene as a DEG.
2. The observed expression of GENE-5376 was approximately 2.50 times higher in group B. Although the gene was unchanged in the simulation, random variation resulted in an apparent expression difference, leading to a FP classification.
3. GENE-582 showed an approximately 58.8% decrease in expression in group B. Its raw p-value was significant, but its FDR exceeded the 0.05 threshold after multiple-testing correction, therefore classified as a FN.
4. GENE-434 showed a decrease in expression in group B compared to group A. The average expression decreased from 45.6 to 19.0, corresponding to an approximately 58.3% reduction. Although the raw p value was below 0.05, the FDR was 0.343, exceeding the significant threshold of 0.05. This suggests that the observed expression difference was not sufficiently significant after multiple-testing correction. Therefore, edgeR failed to identify this gene, resulting in a FN.

## Comparison of edgeR and DESeq2
R script: [3_compare_methods.R](https://github.com/amygchoi/appbio-2026/tree/main/week13/src/3_compare_methods.R)

To determine whether edgeR and DESeq2 produce the same results, I compared the genes identified as differentially expressed by each method using an FDR threshold of 0.05.

```
        Category Count
1   Both methods    64
2     edgeR only     4
3    DESeq2 only    18
4 Neither method  9914
```

### Genes detected only by edgeR
```
# A tibble: 4 × 3
  id        edgeR DESeq2
  <chr>     <lgl> <lgl> 
1 GENE-84   TRUE  FALSE 
2 GENE-1225 TRUE  FALSE 
3 GENE-5389 TRUE  FALSE 
4 GENE-7057 TRUE  FALSE 
```

### Genes detected only by DESeq2
```
# A tibble: 18 × 3
   id        edgeR DESeq2
   <chr>     <lgl> <lgl> 
 1 GENE-582  FALSE TRUE  
 2 GENE-2195 FALSE TRUE  
 3 GENE-2781 FALSE TRUE  
 4 GENE-4890 FALSE TRUE  
 5 GENE-5251 FALSE TRUE  
 6 GENE-5340 FALSE TRUE  
 7 GENE-5654 FALSE TRUE  
 8 GENE-6446 FALSE TRUE  
 9 GENE-35   FALSE TRUE  
10 GENE-83   FALSE TRUE  
11 GENE-663  FALSE TRUE  
12 GENE-755  FALSE TRUE  
13 GENE-871  FALSE TRUE  ß
14 GENE-1874 FALSE TRUE  
15 GENE-4717 FALSE TRUE  
16 GENE-5780 FALSE TRUE  
17 GENE-5797 FALSE TRUE  
18 GENE-8579 FALSE TRUE  
```

## More accurate method?
R script: [4_evaluate_performance.R](https://github.com/amygchoi/appbio-2026/tree/main/week13/src/4_evaluate_performance.R)

To evaluate the performance of edgeR and DESeq2, I calculated four performance metrics using TP, FP, TN, and FN.

### Scoring formulas
- Accuracy = (TP + TN) / (TP + FP + TN + FN)
- Precision = TP / (TP + FP)
- Recall = TP / (TP + FN)
- F1-score = 2 * (Precison * Recall) / (Precision + Recall)

### Results 
```
  Method Accuracy Precision Recall F1_score
  <chr>     <dbl>     <dbl>  <dbl>    <dbl>
1 edgeR     0.987     0.971  0.333    0.496
2 DESeq2    0.986     0.854  0.354    0.5  
```

egdeR showed higher accruacy and precision, while DESeq2 showed higher recall and a slightly higher F1-score. edgeR was more conservative, producing fewere false positives, whereas DESeq2 detected more truly changed genes at the cost of additional false positives. Since the difference is was very small, neither method was clearly superior overall.

## Repeated Simulation
I repeated the simulation using the same parameters but a different random seed.

### Simulation results
| Metric | Run 1 | Run 2 |
|---|---:|---:|
| Random seed | 39 | 86 |
| Total genes | 10,000 | 10,000 |
| Genes with data | 3,501 | 3,551 |
| Changed genes | 198 | 190 |
| Changed genes passing filter | 161 | 166 |
| Genes tested by edgeR | 2,205 | 2,285 |
| Genes tested by DESeq2 | 2,847 | 2,895 |
| Significant DEGs (edgeR) | 68 | 73 |
| Significant DEGs (DESeq2) | 82 | 99 |


### Performance comparison

| Metric | Run 1 (edgeR) | Run 1 (DESeq2) | Run 2 (edgeR) | Run 2 (DESeq2) |
|---|---:|---:|---:|---:|
| TP | 66 | 70 | 70 | 88 |
| FP | 2 | 12 | 3 | 11 |
| TN | 9800 | 9790 | 9807 | 9799 |
| FN | 132 | 128 | 120 | 102 |
| Accuracy | 0.9866 | 0.9860 | 0.9877 | 0.9887 |
| Precision | 0.9706 | 0.8537 | 0.9589 | 0.8889 |
| Recall | 0.3333 | 0.3535 | 0.3684 | 0.4632 |
| F1-score | 0.4962 | 0.5000 | 0.5323 | 0.6090 |

Although the simulation parameters remained the same, different random seeds generated different simulated count data, resulting in different numbers of TP, FP, TN, and FN.
However, some consistent patterns were observed across both runs:
- edgeR produced fewer false positives and had higher precision.
- DESeq2 detected more truly changed genes and had higher recall.
- DESeq2 achieved a higher F1-score.
