# RNA-seq preprocessing of European sea bass under developmental heat

**Author:** Birsen Ekinci, MSc student in Aquaculture, Muğla Sıtkı Koçman University, Türkiye
**Context:** Final project of the *Biological Sequence Analysis* course (Fall 2026)

This repository contains a reproducible Bash pipeline that takes public RNA-seq data from European sea bass (*Dicentrarchus labrax*) from raw SRA runs to cleaned, quality-controlled FASTQ files. It is the first stage of a project asking whether a few weeks of warmer water during the larval stage still leave a mark on gene expression three years later.

## Research question and data

Farmed sea bass larvae are sensitive to water temperature, which affects growth and sex ratio. Marine heatwaves are becoming more frequent, and effects of early temperature can persist into adulthood. This project builds and tests the preprocessing pipeline that I will use to re-analyse public expression data for my MSc thesis on the genomic basis of heat-stress response and temperature-dependent masculinization in sea bass.

The data come from Anastasiadi et al. (2021, *Molecular Ecology*):

| Group | Rearing temperature (7–68 dpf) | GEO series | SRA study |
|---|---|---|---|
| Control | 16.5 ± 1 °C | [GSE125124](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE125124) (farmed fish only) | SRP179635 |
| Heat | 20.5 ± 1 °C | [GSE152444](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE152444) | SRP267293 |

After 68 days post fertilization both groups followed natural temperatures until they were sampled as 3-year-old adults. Libraries are TruSeq Stranded mRNA, sequenced on an Illumina HiSeq 2000 as 76 bp paired-end reads.

**Sample selection.** Only RNA-seq runs were kept (bisulfite/RRBS libraries and wild fish were removed). One run per tissue and group was selected at random with `shuf`, giving 8 runs from brain, muscle, liver and testis ([`samples.tsv`](samples.tsv)).

**Design note.** With one fish per tissue and group there are no biological replicates within a tissue, so the planned expression analysis models the four tissues together (DESeq2 design `~ tissue + condition`), which tests for temperature effects shared across tissues.

## Pipeline

```
SRA runs ─► prefetch + fastq-dump --split-3 ─► FastQC + MultiQC (before)
         ─► fastp (adapter + quality trimming) ─► FastQC + MultiQC (after)
```

| Script | What it does |
|---|---|
| [`scripts/select_samples.sh`](scripts/select_samples.sh) | Picks one RNA-seq run per tissue and group from the SRA Run Selector tables |
| [`scripts/levrek_rnaseq_preprocess.sh`](scripts/levrek_rnaseq_preprocess.sh) | Full pipeline: download, FASTQ conversion, QC, cleaning, QC |
| [`scripts/qc_and_clean.sh`](scripts/qc_and_clean.sh) | QC and cleaning only, for data that are already downloaded |

fastp settings: automatic paired-end adapter detection, sliding-window quality trimming from both ends (Q20), reads with more than 40% of bases below Q20 removed, minimum length 25 bp.

### Running it

```bash
conda env create -f environment.yml
conda activate seqproj
nohup bash scripts/levrek_rnaseq_preprocess.sh samples.tsv > pipeline.log 2>&1 &
```

The pipeline ran on a Linux server (Ubuntu 20.04, 4 CPU cores, 31 GB RAM). Software: SRA Toolkit 3.4.1, FastQC 0.12.1, MultiQC 1.35, fastp 1.4.0. FastQC is pinned to 0.12.1 because version 0.13.0 no longer accepts the `-o` option.

## Results

- **325.0 million read pairs** in 8 runs (16 FASTQ files); **316.2 million (97.3%)** kept after cleaning.
- Q30 share rose in every sample (from 90.6–94.4% to 92.4–95.4%), and the highest adapter signal fell from 0.93% to 0.34%.
- The remaining FastQC flags (per-base sequence content and duplication levels) reflect random-hexamer priming and highly expressed transcripts typical of RNA-seq libraries, not sequencing errors, so reads were not deduplicated or hard-clipped.

Per-sample numbers: [`results/qc_summary.tsv`](results/qc_summary.tsv)

| Before cleaning | After cleaning |
|---|---|
| ![FastQC status before](figures/fig1_fastqc_status_before.png) | ![FastQC status after](figures/fig5_fastqc_status_after.png) |
| ![Mean quality before](figures/fig2_quality_before.png) | ![Mean quality after](figures/fig6_quality_after.png) |
| ![Adapter content before](figures/fig3_adapter_before.png) | ![Adapter content after](figures/fig7_adapter_after.png) |

![fastp filtering per run](figures/fig4_fastp_filtering.png)

## Next steps

Alignment to the European sea bass reference genome, read counting, and a tissue-adjusted comparison of the two temperature groups with DESeq2.

## References

- Anastasiadi, D., Shao, C., Chen, S., & Piferrer, F. (2021). Footprints of global change in marine life: Inferring past environment based on DNA methylation and gene expression marks. *Molecular Ecology*, 30(3), 747–760. https://doi.org/10.1111/mec.15764
- Anastasiadi, D., & Piferrer, F. (2019). Epimutations in developmental genes underlie the onset of domestication in farmed European sea bass. *Molecular Biology and Evolution*, 36(10), 2252–2264. https://doi.org/10.1093/molbev/msz153
- Andrews, S. (2010). FastQC. Babraham Bioinformatics.
- Chen, S., Zhou, Y., Chen, Y., & Gu, J. (2018). fastp: an ultra-fast all-in-one FASTQ preprocessor. *Bioinformatics*, 34(17), i884–i890.
- Ewels, P., Magnusson, M., Lundin, S., & Käller, M. (2016). MultiQC. *Bioinformatics*, 32(19), 3047–3048.
- Grüning, B., et al. (2018). Bioconda. *Nature Methods*, 15(7), 475–476.
