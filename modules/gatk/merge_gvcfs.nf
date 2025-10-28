process MERGE_GVCFS {
    tag "${meta.id}"
    
    container "broadinstitute/gatk:latest"
    
    scratch "$SCRATCH"
    
    input:
    tuple val(meta), path(gvcfs), path(tbis)
    path(fasta)
    path(fai)
    path(dict)
    
    output:
    tuple val(meta), path("*.g.vcf.gz"), emit: gvcf
    tuple val(meta), path("*.g.vcf.gz.tbi"), emit: tbi
    
    script:
    def prefix = "${meta.id}"
    def gvcfs_params = gvcfs.collect{ "-I $it" }.join(' ')
    """
    mkdir -p \$SCRATCH/tmp
    
    gatk --java-options "-Xmx${task.memory.toGiga()}g" \
        MergeVcfs \
        ${gvcfs_params} \
        -O ${prefix}.g.vcf.gz \
        --TMP_DIR \$SCRATCH/tmp
    """
}