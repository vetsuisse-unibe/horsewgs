process SELECT_INDELS {
    tag "${cohort_name}"
    
    publishDir "${params.outdir}/select_variants", mode: 'copy'
    
    input:
    tuple val(cohort_name), path(vcf), path(index)
    path(reference)
    path(fai)
    path(dict)
    
    output:
    tuple val(cohort_name), path("*_INDELs.vcf.gz"), path("*_INDELs.vcf.gz.tbi"), emit: indels
    
    script:
    """
    gatk --java-options "-Xmx${task.memory.toGiga() - 2}g" \
        SelectVariants \
        -R ${reference} \
        -V ${vcf} \
        --select-type-to-exclude SNP \
        -O ${cohort_name}_INDELs.vcf.gz
    """
}
