process SELECT_SNPS {
    tag "${cohort_name}"
    
    publishDir "${params.outdir}/select_variants", mode: 'copy'
    
    input:
    tuple val(cohort_name), path(vcf), path(index)
    path(reference)
    path(fai)
    path(dict)
    
    output:
    tuple val(cohort_name), path("*_SNPs.vcf.gz"), path("*_SNPs.vcf.gz.tbi"), emit: snps
    
    script:
    """
    gatk --java-options "-Xmx${task.memory.toGiga() - 2}g" \
        SelectVariants \
        -R ${reference} \
        -V ${vcf} \
        --select-type-to-include SNP \
        -O ${cohort_name}_SNPs.vcf.gz
    """
}
