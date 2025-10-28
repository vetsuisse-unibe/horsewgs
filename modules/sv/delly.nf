process DELLY {
    tag "${meta.id}_${sv_type}"
    
    container "quay.io/biocontainers/delly:1.1.3--h3198e80_0"
    
    scratch "$SCRATCH"
    
    input:
    tuple val(meta), path(bam), path(bai)
    path(fasta)
    path(fai)
    val(sv_type)
    
    output:
    tuple val(meta), val(sv_type), path("*.bcf"), emit: bcf
    
    script:
    def prefix = "${meta.id}.${sv_type}"
    """
    export OMP_NUM_THREADS=${task.cpus}
    
    delly call \
        -t ${sv_type} \
        -g ${fasta} \
        -o ${prefix}.bcf \
        ${bam}
    """
}