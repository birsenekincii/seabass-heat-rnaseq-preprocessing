#!/usr/bin/env bash
# =====================================================================
# Randomly select one RNA-seq run per tissue and temperature group.
#
# Inputs (exported from the SRA Run Selector):
#   GSE125124.csv  - low-temperature (control) group; also contains RRBS
#                    libraries and wild fish, which are filtered out
#   GSE152444.csv  - high-temperature (heat) group
#
# Output: samples.tsv (two tab-separated columns, no header: SRR  sample_name)
#
# Because selection uses `shuf`, re-running it gives a different set of runs.
# The runs used in this project are listed in samples.tsv at the repository root.
# =====================================================================
set -euo pipefail

: > samples.tsv
for tissue in brain muscle liver testis; do
  control=$(grep -i "RNA-Seq" GSE125124.csv | grep -i "farm" | grep -i "$tissue" | shuf -n1 | cut -d, -f1)
  heat=$(grep -i "RNA-Seq" GSE152444.csv | grep -i "$tissue" | shuf -n1 | cut -d, -f1)
  printf "%s\t%s_control\n%s\t%s_heat\n" "$control" "$tissue" "$heat" "$tissue" >> samples.tsv
done
