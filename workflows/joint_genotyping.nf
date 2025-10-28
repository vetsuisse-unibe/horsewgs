#!/usr/bin/env nextflow

include { CREATE_COHORT_MAP } from '../modules/utils/create_cohort_map'
include { GENOMICSDB_IMPORT } from '../modules/gatk/genomicsdb_import'
include { GENOTYPE_GVCFS } from '../modules/gatk/genotype_gvcfs'
include { GATHER_VCFS } from '../modules/gatk/gather_vcfs'

workflow JOINT_GENOTYPING {
    take:
    gvcf_ch          // channel: [ [meta], gvcf ]
    intervals_ch     // channel: interval strings
    reference_ch
    fai_ch
    dict_ch
    
    main:
    // Collect all gVCF files
    gvcfs_collected = gvcf_ch
        .map { meta, gvcf -> gvcf }
        .collect()
    
    // Create cohort map
    CREATE_COHORT_MAP(gvcfs_collected)
    
    // Run GenomicsDBImport for each interval
    GENOMICSDB_IMPORT(
        CREATE_COHORT_MAP.out.map,
        intervals_ch
    )
    
    // Joint genotype each interval
    GENOTYPE_GVCFS(
        GENOMICSDB_IMPORT.out.db,
        reference_ch,
        fai_ch,
        dict_ch
    )
    
    // Gather all interval VCFs into final cohort VCF
    vcfs_collected = GENOTYPE_GVCFS.out.vcf
        .map { interval_id, vcf -> [interval_id, vcf] }
        .toSortedList { a, b -> a[0] <=> b[0] }  // Sort by interval_id (0000, 0001, etc.)
        .map { sorted_list -> sorted_list.collect { it[1] } }  // Extract just the VCF files
        .flatten()
        .collect()
    
    GATHER_VCFS(vcfs_collected)
    
    emit:
    cohort_map = CREATE_COHORT_MAP.out.map
    vcf = GATHER_VCFS.out.vcf
    index = GATHER_VCFS.out.index
}
