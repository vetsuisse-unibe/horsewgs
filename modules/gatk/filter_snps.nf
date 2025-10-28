process FILTER_SNPS {
    tag "${cohort_name}"
    
    publishDir "${params.outdir}/filtered_variants", mode: 'copy'
    
    input:
    tuple val(cohort_name), path(vcf), path(index)
    path(reference)
    path(fai)
    path(dict)
    
    output:
    tuple val(cohort_name), path("*_SNPs_filtered.vcf.gz"), path("*_SNPs_filtered.vcf.gz.tbi"), emit: filtered_snps
    
    script:
    // GATK hard-filtering recommendations for SNPs
    """
    gatk --java-options "-Xmx${task.memory.toGiga() - 2}g" \
        VariantFiltration \
        -R ${reference} \
        -V ${vcf} \
        -O ${cohort_name}_SNPs_filtered.vcf.gz \
        --filter-name "QD_filter" --filter-expression "QD < 2.0" \
        --filter-name "FS_filter" --filter-expression "FS > 60.0" \
        --filter-name "MQ_filter" --filter-expression "MQ < 40.0" \
        --filter-name "SOR_filter" --filter-expression "SOR > 3.0" \
        --filter-name "MQRankSum_filter" --filter-expression "MQRankSum < -12.5" \
        --filter-name "ReadPosRankSum_filter" --filter-expression "ReadPosRankSum < -8.0"
    """
}
