#!/usr/bin/env nextflow

process FASTP {
    tag "${meta.readgroup}"

    input:
    tuple val(meta), path(reads1), path(reads2)

    output:
    tuple val(meta), path("${meta.readgroup}_1.trimmed.fastq.gz"), path("${meta.readgroup}_2.trimmed.fastq.gz"), emit: reads
    path("*.json"), emit: json
    path("*.html"), emit: html

    script:
    """
    fastp \\
        --in1 ${reads1} \\
        --in2 ${reads2} \\
        --out1 ${meta.readgroup}_1.trimmed.fastq.gz \\
        --out2 ${meta.readgroup}_2.trimmed.fastq.gz \\
        --json ${meta.readgroup}.fastp.json \\
        --html ${meta.readgroup}.fastp.html \\
        --thread ${task.cpus} \\
        --detect_adapter_for_pe \\
        --correction \\
        --cut_front \\
        --cut_tail \\
        --cut_window_size 4 \\
        --cut_mean_quality 15 \\
        --qualified_quality_phred 15 \\
        --unqualified_percent_limit 40 \\
        --n_base_limit 5 \\
        --length_required 36
    """
}