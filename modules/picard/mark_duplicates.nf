#!/usr/bin/env nextflow

process MARK_DUPLICATES {
    tag "${meta.id}"

    input:
    tuple val(meta), path(bam)
    tuple val(meta), path(bai)

    output:
    tuple val(meta), path("*.dedup.bam"), emit: bam
    tuple val(meta), path("*.dedup.bam.bai"), emit: bai
    path("*.metrics.txt"), emit: metrics

    script:
    """
    mkdir -p tmp

    java -jar \$EBROOTPICARD/picard.jar MarkDuplicates \\
        INPUT=${bam} \\
        OUTPUT=${meta.id}.dedup.bam \\
        METRICS_FILE=${meta.id}.dedup.metrics.txt \\
        REMOVE_DUPLICATES=false \\
        ASSUME_SORTED=true \\
        VALIDATION_STRINGENCY=SILENT \\
        CREATE_INDEX=true \\
        TMP_DIR=tmp

    mv ${meta.id}.dedup.bai ${meta.id}.dedup.bam.bai
    """
}