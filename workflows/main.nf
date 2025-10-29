#!/usr/bin/env nextflow

nextflow.enable.dsl = 2

// Import workflows
include { QC } from './qc'
include { ALIGN } from './align'
include { VARIANT_CALLING } from './variant_calling'
include { JOINT_GENOTYPING } from './joint_genotyping'
include { FILTER_ANNOTATE } from './filter_annotate'

// Default parameters
params.input = null
params.outdir = 'results'
params.reference = "/data/references/Equus_caballus/NCBI/TB-T2T/Sequence/TB-T2T_genomic.chr.fa"
params.scatter_size = 50
params.run_joint_genotyping = false
params.run_filter_annotate = false
params.intervals_file = null
params.cohort_name = "cohort"
params.snpeff_db = "EquCab3.0"

// Print help message
def helpMessage() {
    log.info"""
    Horse Genome Analysis Pipeline
    =============================
    Usage:
      nextflow run main.nf --input samplesheet.tsv

    Mandatory arguments:
      --input        Path to samplesheet TSV file

    Optional arguments:
      --outdir       Output directory (default: 'results')
      --scatter_size Number of intervals for variant calling (default: 50)
    """.stripIndent()
}

// Show help message if --help specified
if (params.help) {
    helpMessage()
    exit 0
}

// Validate inputs
if (!params.input) {
    exit 1, "Input samplesheet not specified!"
}

// Create input channels
workflow {
    // Reference files (as value channels for reuse)
    reference_ch = Channel.value(file(params.reference))
    fai_ch = Channel.value(file(params.fai))
    dict_ch = Channel.value(file(params.dict))
    
    // Run joint genotyping mode (skip QC/ALIGN/VARIANT_CALLING)
    if (params.run_joint_genotyping) {
        if (!params.intervals_file) {
            error "Joint genotyping requires --intervals_file parameter"
        }
        
        // Create intervals channel from scattered interval files
        intervals_ch = Channel
            .fromPath("${params.intervals_file}/*.interval_list")
            .map { file -> 
                def interval_name = file.baseName.replaceAll('-scattered', '')
                return [interval_name, file]
            }
        
        // Collect ALL gVCF files from final_gvcf_dir for joint genotyping
        all_gvcfs_ch = Channel
            .fromPath("${params.final_gvcf_dir}/*.g.vcf.gz")
            .map { gvcf -> 
                def sample = gvcf.baseName.replaceAll('.g.vcf', '')
                return [[id: sample], gvcf]
            }
        
        // Run joint genotyping with ALL samples
        JOINT_GENOTYPING(
            all_gvcfs_ch,
            intervals_ch,
            reference_ch,
            fai_ch,
            dict_ch
        )
        
        // Optionally run filtering and annotation on joint-called VCF
        if (params.run_filter_annotate) {
            FILTER_ANNOTATE(
                JOINT_GENOTYPING.out.vcf,
                reference_ch,
                fai_ch,
                dict_ch,
                params.snpeff_db
            )
        }
    } else {
        // Run full pipeline to generate GVCFs (QC → ALIGN → VARIANT_CALLING)
        // Read samplesheet
        Channel
            .fromPath(params.input)
            .splitCsv(header:true, sep:'\t')
            .map { row -> 
                def meta = [
                    id: row.sample_name,
                    sample: row.sample_name,
                    readgroup: row.readgroup_name,
                    library: row.library_name,
                    platform_unit: row.platform_unit,
                    platform: row.platform_name,
                    center: row.sequencing_center,
                    breed: row.breed
                ]
                return [ meta, file(row.fastq_1), file(row.fastq_2) ]
            }
            .set { reads_ch }
        
        bwa_index_ch = Channel.fromPath("${params.reference}.{amb,ann,bwt,pac,sa}").collect()
        
        // Run quality control workflow
        QC(reads_ch)
        
        // Run alignment workflow
        ALIGN(QC.out.reads, reference_ch, bwa_index_ch)
        
        // Run variant calling workflow
        VARIANT_CALLING(
            ALIGN.out.bam,
            ALIGN.out.bai,
            reference_ch,
            fai_ch,
            dict_ch
        )
    }
}

workflow.onComplete {
    log.info "Pipeline completed at: $workflow.complete"
    log.info "Execution status: ${ workflow.success ? 'OK' : 'failed' }"
    log.info "Execution duration: $workflow.duration"
}