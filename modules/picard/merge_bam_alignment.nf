process MERGE_BAM_ALIGNMENT {
    tag "${meta.id}"
    
    container "broadinstitute/picard:latest"
    
    scratch "$SCRATCH"
    
    input:
    tuple val(meta), path(ubam), path(aligned_bam)
    path(fasta)
    
    output:
    tuple val(meta), path("*.merged.bam"), emit: bam
    
    script:
    def prefix = "${meta.id}"
    """
    mkdir -p \$SCRATCH/tmp
    
    picard MergeBamAlignment \
        VALIDATION_STRINGENCY=SILENT \
        EXPECTED_ORIENTATIONS=FR \
        ATTRIBUTES_TO_RETAIN=X0 \
        ALIGNED_BAM=${aligned_bam} \
        UNMAPPED_BAM=${ubam} \
        OUTPUT=${prefix}.merged.bam \
        REFERENCE_SEQUENCE=${fasta} \
        PAIRED_RUN=true \
        SORT_ORDER="unsorted" \
        IS_BISULFITE_SEQUENCE=false \
        ALIGNED_READS_ONLY=false \
        CLIP_ADAPTERS=false \
        MAX_RECORDS_IN_RAM=2000000 \
        ADD_MATE_CIGAR=true \
        MAX_INSERTIONS_OR_DELETIONS=-1 \
        PRIMARY_ALIGNMENT_STRATEGY=MostDistant \
        UNMAPPED_READ_STRATEGY=COPY_TO_TAG \
        ALIGNER_PROPER_PAIR_FLAGS=true \
        UNMAP_CONTAMINANT_READS=true \
        TMP_DIR=\$SCRATCH/tmp
    """
}