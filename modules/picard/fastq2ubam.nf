process FASTQ_TO_UBAM {
    tag "${meta.id}"
    
    container "broadinstitute/picard:latest"
    
    input:
    tuple val(meta), path(reads1), path(reads2)
    
    output:
    tuple val(meta), path("*.unmapped.bam"), emit: ubam
    
    script:
    """
    picard FastqToSam \
        FASTQ=${reads1} \
        FASTQ2=${reads2} \
        OUTPUT=${meta.id}.unmapped.bam \
        READ_GROUP_NAME=${meta.id} \
        SAMPLE_NAME=${meta.sample} \
        LIBRARY_NAME=${meta.library} \
        PLATFORM_UNIT=${meta.platform_unit} \
        PLATFORM=${meta.platform} \
        SEQUENCING_CENTER=${meta.center}
    """
}