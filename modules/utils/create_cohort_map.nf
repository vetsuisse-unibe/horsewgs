process CREATE_COHORT_MAP {
    tag "cohort_map"
    
    publishDir "${params.outdir}/cohort_maps", mode: 'copy'
    
    input:
    path(gvcfs)
    
    output:
    path("cohort_map.txt"), emit: map
    
    script:
    """
    # Create cohort map in format: SAMPLE_NAME\tPATH_TO_GVCF
    for gvcf in ${gvcfs}; do
        sample=\$(basename \$gvcf .g.vcf.gz)
        echo -e "\${sample}\t\$(readlink -f \$gvcf)"
    done > cohort_map.txt
    
    # Print summary
    echo "Created cohort map with \$(wc -l < cohort_map.txt) samples"
    """
}
