#!/usr/bin/env bash
# =====================================================================
# European sea bass (Dicentrarchus labrax) RNA-seq preprocessing
# Control (low temperature, GSE125124) vs. heat (high temperature, GSE152444)
# 4 tissues x 2 groups = 8 samples (one randomly selected fish per tissue/group)
#
# Steps: download (.sra) -> FASTQ conversion -> FastQC + MultiQC (before)
#        -> cleaning with fastp -> FastQC + MultiQC (after)
#
# samples.tsv: two tab-separated columns, no header -> SRR  sample_name
#
# Usage:
#   nohup bash scripts/levrek_rnaseq_preprocess.sh samples.tsv > pipeline.log 2>&1 &
# =====================================================================
set -euo pipefail

SAMPLES=${1:-samples.tsv}
THREADS=4
MAX_SPOTS=""   # full data; if disk space is short, e.g. MAX_SPOTS=5000000

mkdir -p raw qc_before clean qc_after fastp_reports logs

# Record software versions for the report
{
  echo "Date: $(date)"
  fastq-dump --version 2>&1 | grep -m1 "[0-9]" || true
  prefetch --version 2>&1 | grep -m1 "[0-9]" || true
  fastqc --version
  multiqc --version
  fastp --version 2>&1
} > logs/software_versions.txt

# 1) Download and .sra -> FASTQ conversion
while IFS=$'\t' read -r SRR NAME; do
  [[ -z "${SRR:-}" || "$SRR" == \#* ]] && continue
  echo ">> [$(date +%H:%M)] downloading $SRR ($NAME)"
  if [[ -n "$MAX_SPOTS" ]]; then
    fastq-dump --gzip --split-3 -X "$MAX_SPOTS" --outdir raw/ "$SRR"
  else
    prefetch "$SRR" --max-size 100G -O raw/
    fastq-dump --gzip --split-3 --outdir raw/ "raw/$SRR/$SRR.sra"
    rm -rf "raw/$SRR"   # delete the .sra file after conversion
  fi
done < "$SAMPLES"

# 2) Quality control BEFORE cleaning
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
fastqc -t "$THREADS" -o qc_after clean/*.fastq.gz
cp fastp_reports/*.json qc_after/   # so that MultiQC also includes the fastp summary
multiqc qc_after -o qc_after -n multiqc_after.html

echo ">> [$(date +%H:%M)] Done."
