#!/usr/bin/env nextflow

process MERGE_BAMS {
    tag "${meta.id}"

    input:
    tuple val(meta), path(bams)

    output:
    tuple val(meta), path("*.merged.bam"), emit: bam
    tuple val(meta), path("*.merged.bam.bai"), emit: bai

    script:
    def bam_list = bams instanceof List ? bams.join(' ') : bams
    """
    # If only one BAM, just rename it
    if [ ${bams instanceof List ? bams.size() : 1} -eq 1 ]; then
        cp ${bam_list} ${meta.id}.merged.bam
    else
        # Merge multiple BAMs
        samtools merge \
            -@ ${task.cpus} \
            ${meta.id}.merged.bam \
            ${bam_list}
    fi

    # Index the merged BAM
    samtools index ${meta.id}.merged.bam
    """
}
