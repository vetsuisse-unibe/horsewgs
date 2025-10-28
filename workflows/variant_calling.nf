#!/usr/bin/env nextflow

process HAPLOTYPE_CALLER {
    tag "${meta.id}"
    
    publishDir "${params.final_gvcf_dir}", mode: 'copy'
    
    input:
    tuple val(meta), path(bam)
    tuple val(meta), path(bai)
    path(reference)
    path(fai)
    path(dict)
    
    output:
    tuple val(meta), path("*.g.vcf.gz"), emit: gvcf
    tuple val(meta), path("*.g.vcf.gz.tbi"), emit: index
    
    script:
    def mem_gb = task.memory.toGiga() - 4  // Reserve 4GB for GATK overhead
    """
    gatk --java-options "-Xmx${mem_gb}g" \
        HaplotypeCaller \
        -R ${reference} \
        -I ${bam} \
        -O "${meta.id}.g.vcf.gz" \
        -ERC GVCF \
        --native-pair-hmm-threads ${task.cpus}
    """
}

workflow VARIANT_CALLING {
    take:
    bam_ch
    bai_ch
    reference_ch
    fai_ch
    dict_ch
    
    main:
    HAPLOTYPE_CALLER(bam_ch, bai_ch, reference_ch, fai_ch, dict_ch)
    
    emit:
    gvcf = HAPLOTYPE_CALLER.out.gvcf
    index = HAPLOTYPE_CALLER.out.index
}