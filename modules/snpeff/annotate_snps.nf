process ANNOTATE_SNPS {
    tag "${cohort_name}"
    
    publishDir "${params.outdir}/annotated_variants", mode: 'copy'
    
    input:
    tuple val(cohort_name), path(vcf), path(index)
    val(snpeff_db)
    
    output:
    tuple val(cohort_name), path("*_SNPs_annotated.vcf.gz"), emit: annotated_snps
    path("*_SNPs_snpEff_summary.html"), emit: snpeff_report
    
    script:
    """
    snpEff -Xmx${task.memory.toGiga() - 2}g \
        ${snpeff_db} \
        -stats ${cohort_name}_SNPs_snpEff_summary.html \
        -v \
        ${vcf} | \
        bgzip -c > ${cohort_name}_SNPs_annotated.vcf.gz
    
    tabix -p vcf ${cohort_name}_SNPs_annotated.vcf.gz
    """
}
