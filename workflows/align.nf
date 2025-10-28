#!/usr/bin/env nextflow

include { MARK_DUPLICATES } from '../modules/picard/mark_duplicates'
include { MERGE_BAMS } from '../modules/samtools/merge_bams'

process BWA_MEM {
    tag "${meta.readgroup}"
    
    input:
    tuple val(meta), path(reads1), path(reads2)
    path(reference)
    path(bwa_index)
    
    output:
    tuple val(meta), path("*.bam"), emit: bam
    tuple val(meta), path("*.bai"), emit: bai
    
    script:
    """
    # Create read group string
    RG="@RG\\tID:${meta.readgroup}\\tPL:${meta.platform}\\tPU:${meta.platform_unit}\\tLB:${meta.library}\\tSM:${meta.sample}\\tCN:${meta.center}"
    
    # Align reads
    bwa mem \
        -M \
        -t ${task.cpus} \
        -R "\${RG}" \
        ${reference} \
        ${reads1} ${reads2} \
    | samtools sort -@ ${task.cpus} -m 4G \
        -o "${meta.readgroup}.sorted.bam"
    
    # Index BAM
    samtools index "${meta.readgroup}.sorted.bam"
    """
}

workflow ALIGN {
    take:
    reads_ch
    reference_ch
    bwa_index_ch

    main:
    // Align each read group
    BWA_MEM(reads_ch, reference_ch, bwa_index_ch)

    // Group BAMs by sample ID and collect all BAMs for each sample
    grouped_bams = BWA_MEM.out.bam
        .map { meta, bam ->
            // Create new meta with sample as ID
            def sample_meta = [
                id: meta.sample,
                sample: meta.sample,
                platform: meta.platform,
                center: meta.center
            ]
            [sample_meta.sample, sample_meta, bam]
        }
        .groupTuple(by: 0)
        .map { sample, metas, bams ->
            // Use the first meta (they're all the same per sample)
            [metas[0], bams]
        }

    // Merge BAMs per sample
    MERGE_BAMS(grouped_bams)

    // Mark duplicates on merged BAMs
    MARK_DUPLICATES(MERGE_BAMS.out.bam, MERGE_BAMS.out.bai)

    emit:
    bam = MARK_DUPLICATES.out.bam
    bai = MARK_DUPLICATES.out.bai
    metrics = MARK_DUPLICATES.out.metrics
}