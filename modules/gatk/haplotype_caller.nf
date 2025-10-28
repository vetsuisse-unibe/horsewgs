process HAPLOTYPE_CALLER {
    tag "${meta.id}_${interval_id}"
    
    container "broadinstitute/gatk:latest"
    
    scratch "$SCRATCH"
    
    input:
    tuple val(meta), path(cram), path(crai), val(interval_id), path(interval_file)
    path(fasta)
    path(fai)
    path(dict)
    
    output:
    tuple val(meta), val(interval_id), path("*.g.vcf.gz"), emit: gvcf
    tuple val(meta), val(interval_id), path("*.g.vcf.gz.tbi"), emit: tbi
    
    script:
    def prefix = "${meta.id}.${interval_id}"
    """
    mkdir -p \$SCRATCH/tmp
    
    gatk --java-options "-Xmx${task.memory.toGiga()}g -XX:GCTimeLimit=50 -XX:GCHeapFreeLimit=10" \
        HaplotypeCaller \
        -R ${fasta} \
        -I ${cram} \
        -L ${interval_file} \
        -O ${prefix}.g.vcf.gz \
        -contamination 0 \
        -ERC GVCF \
        --tmp-dir \$SCRATCH/tmp
    """
}