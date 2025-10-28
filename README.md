# Horse Whole Genome Sequencing Pipeline (Equus caballus)

A comprehensive Nextflow DSL2 pipeline for whole genome sequencing analysis of horse samples using the TB-T2T reference genome assembly.

## Pipeline Overview

This pipeline performs:
1. **Quality Control** - FASTP for read QC and adapter trimming
2. **Alignment** - BWA-MEM alignment to TB-T2T reference
3. **BAM Processing** - Merging, duplicate marking with Picard
4. **Variant Calling** - GATK HaplotypeCaller in GVCF mode
5. **Joint Genotyping** - GenomicsDBImport and GenotypeGVCFs across all samples
6. **Filtering** - Hard filtering of SNPs and INDELs
7. **Annotation** - Functional annotation with snpEff

## Features

- **Modular DSL2 design** with separate workflows and reusable modules
- **SLURM integration** for HPC cluster execution
- **Parallelization** using 100 scattered genomic intervals
- **Resume capability** with Nextflow's `-resume` flag
- **Comprehensive coverage** including autosomes, X chromosome, unplaced contigs, and mitochondrial genome
- **Error handling** for sparse/empty genomic intervals

## Requirements

### Software
- Nextflow >= 24.04.2
- Java 17.0.6
- GATK 4.2.6.1
- BWA-MEM
- Picard 2.25.5
- FastP
- snpEff
- SLURM workload manager

### Reference Files
- TB-T2T horse reference genome (`TB-T2T_genomic.chr.fa`)
- Reference index files (`.fai`, `.dict`)
- BWA index files
- Scattered interval files (100 intervals for parallelization)

## Directory Structure

```
dsl2_wag/
├── workflows/
│   ├── main.nf                    # Main orchestrating workflow
│   ├── qc.nf                      # Quality control workflow
│   ├── align.nf                   # Alignment workflow
│   ├── variant_calling.nf         # HaplotypeCaller workflow
│   ├── joint_genotyping.nf        # Joint genotyping workflow
│   └── filter_annotate.nf         # Filtering and annotation workflow
├── modules/
│   ├── fastp/                     # FastP QC module
│   ├── picard/                    # Picard modules
│   ├── gatk/                      # GATK modules
│   ├── snpeff/                    # snpEff modules
│   └── utils/                     # Utility modules
├── conf/
│   ├── nextflow.config            # Main configuration
│   ├── base.config                # Base process configuration
│   └── slurm.config               # SLURM-specific configuration
├── assets/
│   └── intervals_chromosomes.txt  # Chromosome list (alternative to scattered)
└── submit_joint_genotyping.sh     # SLURM submission script
```

## Quick Start

### 1. Prepare Input Samplesheet

Create a TSV file with sample information:

```tsv
sample_id	fastq_1	fastq_2	read_group
ECA0777	/path/to/ECA0777_R1.fastq.gz	/path/to/ECA0777_R2.fastq.gz	@RG\tID:ECA0777\tSM:ECA0777\tPL:ILLUMINA
```

### 2. Configure Parameters

Edit `conf/nextflow.config` to set:
- Reference genome paths
- Output directories
- Resource limits
- Intervals file location

Key parameters:
```groovy
params {
    ref = "/path/to/TB-T2T_genomic.chr.fa"
    final_gvcf_dir = "/path/to/final_gvcf"
    intervals_file = "/path/to/interval-files-folder-100"
    cohort_name = "my_cohort"
}
```

### 3. Run the Pipeline

**Option A: Full pipeline (alignment + variant calling + joint genotyping)**
```bash
sbatch submit_joint_genotyping.sh
```

**Option B: Run directly with custom parameters**
```bash
nextflow run workflows/main.nf \
    -c conf/nextflow.config \
    -profile unibe \
    -resume \
    --input samplesheet.tsv \
    --outdir results \
    --run_joint_genotyping true \
    --intervals_file /path/to/interval-files-folder-100 \
    --cohort_name my_cohort
```

## Pipeline Steps

### Per-Sample Processing

1. **FASTP**: Quality control and adapter trimming
2. **BWA-MEM**: Alignment to reference genome
3. **MERGE_BAMS**: Merge multiple lanes per sample
4. **MARK_DUPLICATES**: Mark PCR duplicates with Picard
5. **HAPLOTYPE_CALLER**: Call variants in GVCF mode

### Joint Genotyping (Cohort-Level)

6. **CREATE_COHORT_MAP**: Generate sample-to-gVCF mapping file
7. **GENOMICSDB_IMPORT**: Import gVCFs into GenomicsDB (100 parallel jobs)
8. **GENOTYPE_GVCFS**: Joint genotyping per interval (100 parallel jobs)
9. **GATHER_VCFS**: Merge interval VCFs into final cohort VCF

### Optional: Filtering and Annotation

10. **SELECT_SNPS/INDELS**: Separate variant types
11. **FILTER_SNPS/INDELS**: Apply hard filters
12. **ANNOTATE_SNPS/INDELS**: Functional annotation with snpEff
13. **MERGE_VCFS**: Merge filtered variants

## Output Files

```
results/
├── qc/                            # FastP QC reports
├── bam/                           # Aligned BAM files
├── final_gvcf/                    # Per-sample gVCF files
│   ├── sample1.g.vcf.gz
│   └── sample1.g.vcf.gz.tbi
├── cohort_maps/
│   └── cohort_map.txt             # Sample mapping file
├── final_vcf/
│   ├── my_cohort.vcf.gz           # Final joint-called VCF
│   └── my_cohort.vcf.gz.tbi
├── filtered_variants/             # Filtered VCF files (if enabled)
└── annotated_variants/            # Annotated VCF files (if enabled)
```

## Resource Configuration

The pipeline is optimized for SLURM clusters with:
- **HaplotypeCaller**: 8 CPUs, 64GB RAM, 48h
- **GenomicsDBImport**: 4 CPUs, 32GB RAM, 24h per interval
- **GenotypeGVCFs**: 4 CPUs, 32GB RAM, 24h per interval
- **Other processes**: See `conf/slurm.config`

## Parallelization Strategy

The pipeline uses **100 scattered genomic intervals** for optimal parallelization:
- Even distribution (~27Mb per interval)
- Covers all chromosomes (chr1-31, chrX)
- Includes 593 unplaced scaffolds
- Includes mitochondrial genome (chrM)
- 100 parallel GENOMICSDB_IMPORT jobs
- 100 parallel GENOTYPE_GVCFS jobs

## Key Features

### Error Handling
- Automatic retry for SLURM resource limit errors
- Graceful handling of empty genomic intervals
- Optional outputs for sparse data regions

### Memory Management
- Automatic overhead calculation for GATK Java heap
- Minimum memory thresholds to prevent failures
- Dynamic memory scaling with task attempts

### Data Organization
- All gVCF files collected from `final_gvcf_dir`
- Supports adding new samples to existing cohort
- Automatic cohort map generation

## Common Use Cases

### 1. Process New Samples Only
```bash
nextflow run workflows/main.nf \
    -c conf/nextflow.config \
    -profile unibe \
    --input new_samples.tsv \
    --outdir results_new \
    --run_joint_genotyping false
```

### 2. Joint Genotyping with All Samples
```bash
nextflow run workflows/main.nf \
    -c conf/nextflow.config \
    -profile unibe \
    -resume \
    --input samplesheet.tsv \
    --outdir results \
    --run_joint_genotyping true \
    --intervals_file /path/to/interval-files-folder-100 \
    --cohort_name ECA_cohort
```

### 3. Include Filtering and Annotation
```bash
nextflow run workflows/main.nf \
    -c conf/nextflow.config \
    -profile unibe \
    -resume \
    --input samplesheet.tsv \
    --outdir results \
    --run_joint_genotyping true \
    --run_filter_annotate true \
    --intervals_file /path/to/interval-files-folder-100 \
    --cohort_name ECA_cohort \
    --snpeff_db EquCab3.0
```

## Troubleshooting

### Pipeline fails with "gatk: command not found"
- Ensure GATK module is loaded in the environment
- Check `module` directives in `conf/nextflow.config`

### Out of memory errors
- Increase memory allocation in `conf/slurm.config`
- Check memory overhead settings in modules

### Empty interval errors
- The pipeline automatically skips intervals with no data
- This is normal for sparse genomic regions or small sample sizes

### Resume not working
- Check that work directory exists and is accessible
- Verify `-resume` flag is included in command
- Check `.nextflow.log` for detailed information

## Performance

### Expected Runtime (111 samples)
- **Per-sample HaplotypeCaller**: ~12-24h per sample
- **GenomicsDBImport**: ~6-10h per interval (100 parallel)
- **GenotypeGVCFs**: ~4-8h per interval (100 parallel)
- **Total joint genotyping**: ~12-24h with full parallelization

### Disk Space Requirements
- Per-sample gVCF: ~5-15GB
- GenomicsDB workspace: ~100-500GB (depends on sample count)
- Final cohort VCF: ~50-200GB

## Citation

If you use this pipeline, please cite:
- Nextflow: https://www.nextflow.io/
- GATK: https://gatk.broadinstitute.org/
- BWA: http://bio-bwa.sourceforge.net/
- TB-T2T Reference: [Reference publication]

## Contact

For questions or issues, please open an issue on GitHub.

## License

[Specify your license here]
