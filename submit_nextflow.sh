#!/bin/bash
#SBATCH --job-name=nextflow_horse_wgs
#SBATCH --partition=pibu_el8
#SBATCH --time=72:00:00
#SBATCH --mem=8G
#SBATCH --cpus-per-task=2
#SBATCH --output=nextflow_%j.out
#SBATCH --error=nextflow_%j.err

# Load required modules
module load Java/17.0.6

# Set Java environment for Nextflow
export JAVA_HOME=$EBROOTJAVA
export PATH=$JAVA_HOME/bin:$PATH

# Verify Java version
echo "Java version:"
java -version

# Change to working directory
cd /data/projects/p556_Equus_caballus_WGS_analysis/genomeData/nextflow/dsl2_wag

# Run Nextflow pipeline
/data/users/vjaganna/software/nextflow run workflows/main.nf \
    -c conf/nextflow.config \
    -profile unibe \
    -resume \
    --input samplesheet_new_samples.tsv \
    --outdir results_new_samples \
    --reference /data/references/Equus_caballus/NCBI/TB-T2T/Sequence/TB-T2T_genomic.chr.fa

echo "Nextflow pipeline completed"
