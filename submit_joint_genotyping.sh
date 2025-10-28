#!/bin/bash
#SBATCH --job-name=nextflow_joint_genotyping
#SBATCH --output=nextflow_%j.out
#SBATCH --error=nextflow_%j.err
#SBATCH --time=72:00:00
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G
#SBATCH --partition=pibu_el8

# Load required modules
module load Java/17.0.6

# Set Java environment for Nextflow
export JAVA_HOME=$EBROOTJAVA
export PATH=$JAVA_HOME/bin:$PATH

# Verify Java version
echo "Java version:"
java -version

# Run Nextflow pipeline with joint genotyping
/data/users/vjaganna/software/nextflow run workflows/main.nf \
    -c conf/nextflow.config \
    -profile unibe \
    -resume \
    --input samplesheet_new_samples.tsv \
    --outdir results_new_samples \
    --run_joint_genotyping true \
    --intervals_file /data/references/Equus_caballus/NCBI/TB-T2T/Sequence/interval-files-folder-100 \
    --cohort_name ECA_cohort

echo "Nextflow pipeline completed"
