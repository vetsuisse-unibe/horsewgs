#!/usr/bin/env nextflow

include { FASTP } from '../modules/fastp/fastp'

workflow QC {
    take:
    reads_ch

    main:
    FASTP(reads_ch)

    emit:
    reads = FASTP.out.reads
    json = FASTP.out.json
    html = FASTP.out.html
}