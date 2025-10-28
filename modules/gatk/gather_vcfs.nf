process GATHER_VCFS {
    tag "gather_final_vcf"
    
    publishDir "${params.outdir}/final_vcf", mode: 'copy'
    
    input:
    path(vcfs)
    
    output:
    path("${params.cohort_name}.vcf.gz"), emit: vcf
    path("${params.cohort_name}.vcf.gz.tbi"), emit: index
    
    script:
    def input_vcfs = vcfs.collect { "--INPUT $it" }.join(' ')
    def mem_gb = task.memory.toGiga() - 2  // Reserve 2GB for overhead
    """
    gatk --java-options "-Xmx${mem_gb}g" \\
        GatherVcfs \\
        ${input_vcfs} \\
        --OUTPUT ${params.cohort_name}.vcf.gz \\
        --CREATE_INDEX true
    """
}
