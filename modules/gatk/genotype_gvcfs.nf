process GENOTYPE_GVCFS {
    tag "${interval_id}"
    
    scratch true
    errorStrategy 'ignore'  // Skip intervals with no data
    
    input:
    tuple val(interval_id), path(genomicsdb), path(interval_file)
    path(reference)
    path(fai)
    path(dict)
    
    output:
    tuple val(interval_id), path("*.vcf.gz"), emit: vcf, optional: true
    tuple val(interval_id), path("*.vcf.gz.tbi"), emit: index, optional: true
    
    script:
    def mem_gb = task.memory.toGiga() - 4
    if (mem_gb < 2) mem_gb = 2  // Minimum 2GB
    // Use interval file if provided, otherwise use interval_id as chromosome name
    def interval_arg = interval_file.name != 'NO_FILE' ? "-L ${interval_file}" : "-L ${interval_id}"
    """
    mkdir -p \$SCRATCH/tmp
    
    gatk --java-options "-Xmx${mem_gb}g" \\
        GenotypeGVCFs \\
        -R ${reference} \\
        -V gendb://${genomicsdb} \\
        -O cohort_${interval_id}.vcf.gz \\
        --tmp-dir \$SCRATCH/tmp \\
        ${interval_arg} \\
        --max-alternate-alleles 6 \\
        --all-sites
    """
}
