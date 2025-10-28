process MARK_ADAPTERS {
    tag "${meta.id}"
    
    container "broadinstitute/picard:latest"
    
    // Add scratch directive
    scratch "$SCRATCH"
    
    input:
    tuple val(meta), path(ubam)
    
    output:
    tuple val(meta), path("*.marked.bam"), emit: marked_bam
    path "*.metrics.txt", emit: metrics
    
    script:
    def prefix = "${meta.id}"
    """
    mkdir -p \$SCRATCH/tmp
    
    picard MarkIlluminaAdapters \
        INPUT=${ubam} \
        OUTPUT=${prefix}.marked.bam \
        METRICS=${prefix}.adapter_metrics.txt \
        TMP_DIR=\$SCRATCH/tmp
    """
}