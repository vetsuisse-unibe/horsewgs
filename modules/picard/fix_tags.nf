process FIX_TAGS {
    tag "${meta.id}"
    
    container "broadinstitute/gatk:latest"
    
    scratch "$SCRATCH"
    
    input:
    tuple val(meta), path(bam)
    path(fasta)
    path(fai)
    path(dict)
    
    output:
    tuple val(meta), path("*.fixed.bam"), emit: bam
    tuple val(meta), path("*.fixed.bai"), emit: bai
    
    script:
    def prefix = "${meta.id}"
    """
    mkdir -p \$SCRATCH/tmp
    
    gatk SetNmMdAndUqTags \
        --INPUT ${bam} \
        --OUTPUT ${prefix}.fixed.bam \
        --CREATE_INDEX true \
        --CREATE_MD5_FILE true \
        --REFERENCE_SEQUENCE ${fasta} \
        --TMP_DIR \$SCRATCH/tmp
    """
}