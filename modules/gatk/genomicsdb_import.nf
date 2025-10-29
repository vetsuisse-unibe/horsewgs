process GENOMICSDB_IMPORT {
    tag "${interval_id}"
    
    scratch true
    
    input:
    path(cohort_map)
    tuple val(interval_id), path(interval_file)
    
    output:
    tuple val(interval_id), path("genomicsdb_${interval_id}"), path(interval_file), emit: db
    
    script:
    def mem_gb = task.memory.toGiga() - 4
    if (mem_gb < 2) mem_gb = 2  // Minimum 2GB
    // Use interval file if provided, otherwise use interval_id as chromosome name
    def interval_arg = interval_file.name != 'NO_FILE' ? "-L ${interval_file}" : "-L ${interval_id}"
    """
    mkdir -p \$SCRATCH/tmp
    
    gatk --java-options "-Xmx${mem_gb}g" \\
        GenomicsDBImport \\
        --genomicsdb-workspace-path genomicsdb_${interval_id} \\
        --batch-size 50 \\
        ${interval_arg} \\
        --sample-name-map ${cohort_map} \\
        --tmp-dir \$SCRATCH/tmp \\
        --genomicsdb-shared-posixfs-optimizations true \\
        --reader-threads ${task.cpus}
    """
}
