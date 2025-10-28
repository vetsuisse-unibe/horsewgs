process DELLY_MERGE {
    tag "${meta.id}"
    
    container "quay.io/biocontainers/bcftools:1.15--h0ea216a_0"
    
    input:
    tuple val(meta), path(bcfs), path(csis)
    
    output:
    tuple val(meta), path("*.vcf.gz"), emit: vcf
    tuple val(meta), path("*.vcf.gz.tbi"), emit: tbi
    
    script:
    def prefix = "${meta.id}"
    """
    bcftools concat \
        -a \
        -O v \
        -o ${prefix}.tmp.vcf \
        ${bcfs}

    bgzip -c ${prefix}.tmp.vcf > ${prefix}.vcf.gz
    tabix -p vcf ${prefix}.vcf.gz
    rm ${prefix}.tmp.vcf
    """
}