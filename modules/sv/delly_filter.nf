process DELLY_FILTER {
    tag "${meta.id}_${sv_type}"
    
    container "quay.io/biocontainers/bcftools:1.15--h0ea216a_0"
    
    input:
    tuple val(meta), val(sv_type), path(bcf)
    
    output:
    tuple val(meta), val(sv_type), path("*.filtered.bcf.gz"), emit: bcf
    tuple val(meta), val(sv_type), path("*.filtered.bcf.gz.csi"), emit: csi
    
    script:
    def prefix = "${meta.id}.${sv_type}"
    """
    bcftools filter \
        -O b \
        -o ${prefix}.filtered.bcf.gz \
        -i "FILTER == 'PASS'" \
        ${bcf}

    bcftools index ${prefix}.filtered.bcf.gz
    """
}