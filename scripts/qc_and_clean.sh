#!/usr/bin/env bash
# =====================================================================
# Steps 2-4 only: quality control and fastp cleaning on FASTQ files
# that have already been downloaded to raw/.
#
# Used to resume the pipeline after the first run stopped at FastQC
# (FastQC 0.13.0 no longer accepts -o; version 0.12.1 was installed instead).
#
# Usage:
#   nohup bash scripts/qc_and_clean.sh samples.tsv > qc_clean.log 2>&1 &
# =====================================================================
set -euo pipefail

SAMPLES=${1:-samples.tsv}
THREADS=4

mkdir -p qc_before clean qc_after fastp_reports logs

{
  echo "Date: $(date)"
  fastq-dump --version 2>&1 | grep -m1 "[0-9]" || true
  fastqc --version
  multiqc --version
  fastp --version 2>&1
} > logs/software_versions.txt

# 2) Quality control BEFORE cleaning
echo ">> [$(date +%H:%M)] FastQC (before)"
fastqc -t "$THREADS" -o qc_before raw/*.fastq.gz
multiqc qc_before -o qc_before -n multiqc_before.html

# 3) Cleaning with fastp
while IFS=$'\t' read -r SRR NAME; do
  [[ -z "${SRR:-}" || "$SRR" == \#* ]] && continue
  echo ">> [$(date +%H:%M)] fastp: $NAME"
  fastp \
    --in1 raw/${SRR}_1.fastq.gz \
    --in2 raw/${SRR}_2.fastq.gz \
    --out1 clean/${NAME}_1.fastq.gz \
    --out2 clean/${NAME}_2.fastq.gz \
    --detect_adapter_for_pe \
    --cut_front --cut_tail --cut_mean_quality 20 \
    --qualified_quality_phred 20 \
    --length_required 25 \
    --thread "$THREADS" \
    --html fastp_reports/${NAME}_fastp.html \
    --json fastp_reports/${NAME}_fastp.json
done < "$SAMPLES"

# 4) Quality control AFTER cleaning
echo ">> [$(date +%H:%M)] FastQC (after)"
fastqc -t "$THREADS" -o qc_after clean/*.fastq.gz
cp fastp_reports/*.json qc_after/
multiqc qc_after -o qc_after -n multiqc_after.html

echo ">> [$(date +%H:%M)] Done."
