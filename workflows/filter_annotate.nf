#!/usr/bin/env nextflow

include { SELECT_SNPS } from '../modules/gatk/select_snps'
include { SELECT_INDELS } from '../modules/gatk/select_indels'
include { FILTER_SNPS } from '../modules/gatk/filter_snps'
include { FILTER_INDELS } from '../modules/gatk/filter_indels'
include { ANNOTATE_SNPS } from '../modules/snpeff/annotate_snps'
include { ANNOTATE_INDELS } from '../modules/snpeff/annotate_indels'
include { MERGE_VCFS } from '../modules/gatk/merge_vcfs'

workflow FILTER_ANNOTATE {
    take:
    vcf_ch           // channel: [ cohort_name, vcf, index ]
    reference_ch
    fai_ch
    dict_ch
    snpeff_db        // value: snpEff database name (e.g., 'EquCab3.0')
    
    main:
    // Step 1: Select SNPs and INDELs separately
    SELECT_SNPS(vcf_ch, reference_ch, fai_ch, dict_ch)
    SELECT_INDELS(vcf_ch, reference_ch, fai_ch, dict_ch)
    
    // Step 2: Apply hard filters
    FILTER_SNPS(
        SELECT_SNPS.out.snps,
        reference_ch,
        fai_ch,
        dict_ch
    )
    
    FILTER_INDELS(
        SELECT_INDELS.out.indels,
        reference_ch,
        fai_ch,
        dict_ch
    )
    
    // Step 3: Annotate variants with snpEff
    ANNOTATE_SNPS(
        FILTER_SNPS.out.filtered_snps,
        snpeff_db
    )
    
    ANNOTATE_INDELS(
        FILTER_INDELS.out.filtered_indels,
        snpeff_db
    )
    
    // Step 4: Merge filtered SNPs and INDELs back together
    merged_input = FILTER_SNPS.out.filtered_snps
        .join(FILTER_INDELS.out.filtered_indels)
    
    MERGE_VCFS(
        merged_input,
        reference_ch,
        fai_ch,
        dict_ch
    )
    
    emit:
    raw_snps = SELECT_SNPS.out.snps
    raw_indels = SELECT_INDELS.out.indels
    filtered_snps = FILTER_SNPS.out.filtered_snps
    filtered_indels = FILTER_INDELS.out.filtered_indels
    annotated_snps = ANNOTATE_SNPS.out.annotated_snps
    annotated_indels = ANNOTATE_INDELS.out.annotated_indels
    merged_vcf = MERGE_VCFS.out.merged_vcf
    snp_report = ANNOTATE_SNPS.out.snpeff_report
    indel_report = ANNOTATE_INDELS.out.snpeff_report
}
