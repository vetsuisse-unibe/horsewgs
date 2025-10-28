process MERGE_VCFS {
    tag "${cohort_name}"
    
    publishDir "${params.outdir}/final_filtered_vcf", mode: 'copy'
    
    input:
    tuple val(cohort_name), path(snps_vcf), path(snps_idx), path(indels_vcf), path(indels_idx)
    path(reference)
    path(fai)
    path(dict)
    
    output:
    tuple val(cohort_name), path("*_filtered_merged.vcf.gz"), path("*_filtered_merged.vcf.gz.tbi"), emit: merged_vcf
    
    script:
    """
    gatk --java-options "-Xmx${task.memory.toGiga() - 2}g" \
        MergeVcfs \
        -I ${snps_vcf} \
        -I ${indels_vcf} \
        -O ${cohort_name}_filtered_merged.vcf.gz \
        -D ${dict}
    """
}
