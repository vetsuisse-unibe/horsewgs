process FILTER_INDELS {
    tag "${cohort_name}"
    
    publishDir "${params.outdir}/filtered_variants", mode: 'copy'
    
    input:
    tuple val(cohort_name), path(vcf), path(index)
    path(reference)
    path(fai)
    path(dict)
    
    output:
    tuple val(cohort_name), path("*_INDELs_filtered.vcf.gz"), path("*_INDELs_filtered.vcf.gz.tbi"), emit: filtered_indels
    
    script:
    // GATK hard-filtering recommendations for INDELs
    """
    gatk --java-options "-Xmx${task.memory.toGiga() - 2}g" \
        VariantFiltration \
        -R ${reference} \
        -V ${vcf} \
        -O ${cohort_name}_INDELs_filtered.vcf.gz \
        --filter-name "QD_filter" --filter-expression "QD < 2.0" \
        --filter-name "FS_filter" --filter-expression "FS > 200.0" \
        --filter-name "SOR_filter" --filter-expression "SOR > 10.0" \
        --filter-name "ReadPosRankSum_filter" --filter-expression "ReadPosRankSum < -20.0"
    """
}
