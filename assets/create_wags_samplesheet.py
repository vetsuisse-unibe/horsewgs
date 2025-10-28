#!/usr/bin/env python3

import os
import csv
import re
import argparse
from pathlib import Path
from collections import defaultdict
from datetime import datetime

# Default values
DEFAULT_FASTQ_DIR = "/data/projects/p556_Equus_caballus_WGS_analysis/genomeData/nextflow/rawData"
DEFAULT_OUTPUT = "samplesheet_new_samples.tsv"
DEFAULT_SAMPLES = ["ECA0777", "ECA0778", "ECA0779"]
DEFAULT_BREED = "Sport Pony"
DEFAULT_CENTER = "UNIBE"

def extract_fastq_info(filename):
    """Extract information from FASTQ filename."""
    # Regular expressions for different filename patterns
    patterns = [
        # Pattern for files like: EMO004_S3_H5HJGDSXX_R1.fastq.gz
        r'(?P<sample>[^_]+)_S(?P<sample_number>\d+)_(?P<flowcell>[A-Z0-9]+)_R(?P<read>[12])',
        # Pattern for files like: ECA0469_L1_R1_001_K0tB74wuJZcl.fastq.gz
        r'(?P<sample>[^_]+)_L(?P<lane>\d+)_R(?P<read>[12])_\d+',
        # Pattern for files like: ECA0777_L1_R1_001_E3ILQrW0jAw1.fastq.gz
        r'(?P<sample>[^_]+)_L(?P<lane>\d+)_R(?P<read>[12])_\d+_(?P<hash>[A-Za-z0-9]+)'
    ]
    
    for pattern in patterns:
        match = re.match(pattern, filename)
        if match:
            info = match.groupdict()
            return info
    return None

def group_fastq_files(fastq_dir, sample_list=None):
    """Group FASTQ files by sample name.
    
    Args:
        fastq_dir: Path to directory containing FASTQ files
        sample_list: List of sample names to include. If None, include all samples.
    """
    samples_dict = defaultdict(lambda: {'R1': [], 'R2': []})
    
    for fastq_file in Path(fastq_dir).glob('*.fastq.gz'):
        info = extract_fastq_info(fastq_file.name)
        if info:
            sample_name = info['sample']
            # Only process specified samples (or all if sample_list is None)
            if sample_list is None or sample_name in sample_list:
                read_number = info['read']
                samples_dict[sample_name][f'R{read_number}'].append(str(fastq_file))

    return samples_dict

def create_sample_entries(fastq_dir, sample_list=None, breed=DEFAULT_BREED, center=DEFAULT_CENTER):
    """Create sample entries in TSV format.
    
    Args:
        fastq_dir: Path to directory containing FASTQ files
        sample_list: List of sample names to include
        breed: Breed name for samples
        center: Sequencing center name
    """
    samples_dict = group_fastq_files(fastq_dir, sample_list)
    entries = []
    
    for sample_name in sorted(samples_dict.keys()):
        fastqs = samples_dict[sample_name]
        
        # Skip if we don't have both R1 and R2
        if not (fastqs['R1'] and fastqs['R2']):
            print(f"Warning: Incomplete pair for sample {sample_name}")
            continue
        
        # Process each pair of FASTQ files
        for idx, (r1, r2) in enumerate(zip(sorted(fastqs['R1']), sorted(fastqs['R2']))):
            # Extract information from R1 filename
            r1_info = extract_fastq_info(Path(r1).name)
            if not r1_info:
                continue
                
            # Get flowcell ID and lane
            flowcell = r1_info.get('flowcell', 'UNKNOWN')
            lane = r1_info.get('lane', str(idx+1))
            
            # Create unique readgroup name using letter suffix (A, B, C, etc.)
            readgroup_name = f"{sample_name}_{chr(65+idx)}"  # A, B, C, etc.
            
            # Create entry
            entry = {
                'breed': breed,
                'sample_name': sample_name,
                'readgroup_name': readgroup_name,
                'fastq_1': r1,
                'fastq_2': r2,
                'library_name': f"illumina-{sample_name}",
                'platform_unit': f"{flowcell}.{lane}.{readgroup_name}",
                'flowcell': flowcell,
                'run_date': datetime.now().strftime('%Y-%m-%dT%H:%M:%S'),
                'platform_name': 'illumina',
                'sequencing_center': center
            }
            entries.append(entry)
    
    return entries

def write_samplesheet(entries, output_file):
    """Write the samplesheet in TSV format.
    
    Args:
        entries: List of sample entry dictionaries
        output_file: Path to output TSV file
    """
    headers = [
        'breed',
        'sample_name',
        'readgroup_name',
        'fastq_1',
        'fastq_2',
        'library_name',
        'platform_unit',
        'flowcell',
        'run_date',
        'platform_name',
        'sequencing_center'
    ]
    
    with open(output_file, 'w', newline='') as f:
        writer = csv.DictWriter(f, fieldnames=headers, delimiter='\t')
        writer.writeheader()
        for entry in entries:
            writer.writerow(entry)
    
    print(f"Created {output_file} with {len(entries)} entries")

def parse_arguments():
    """Parse command line arguments."""
    parser = argparse.ArgumentParser(
        description='Create a samplesheet TSV file from FASTQ files',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
  # Process specific samples from a directory
  %(prog)s -d /path/to/fastqs -s ECA0777 ECA0778 ECA0779
  
  # Process all samples in a directory
  %(prog)s -d /path/to/fastqs -o all_samples.tsv
  
  # Specify breed and sequencing center
  %(prog)s -d /path/to/fastqs -s ECA0777 -b "Thoroughbred" -c "SequencingLab"
        """
    )
    
    parser.add_argument(
        '-d', '--fastq-dir',
        default=DEFAULT_FASTQ_DIR,
        help=f'Directory containing FASTQ files (default: {DEFAULT_FASTQ_DIR})'
    )
    
    parser.add_argument(
        '-s', '--samples',
        nargs='+',
        help='Sample names to include (e.g., ECA0777 ECA0778). If not specified, all samples are included.'
    )
    
    parser.add_argument(
        '-o', '--output',
        default=DEFAULT_OUTPUT,
        help=f'Output samplesheet file (default: {DEFAULT_OUTPUT})'
    )
    
    parser.add_argument(
        '-b', '--breed',
        default=DEFAULT_BREED,
        help=f'Breed name for samples (default: {DEFAULT_BREED})'
    )
    
    parser.add_argument(
        '-c', '--center',
        default=DEFAULT_CENTER,
        help=f'Sequencing center name (default: {DEFAULT_CENTER})'
    )
    
    return parser.parse_args()

def main():
    """Main function."""
    args = parse_arguments()
    
    # Check if FASTQ directory exists
    if not Path(args.fastq_dir).exists():
        print(f"Error: FASTQ directory does not exist: {args.fastq_dir}")
        return 1
    
    print(f"Scanning FASTQ files in: {args.fastq_dir}")
    if args.samples:
        print(f"Processing samples: {', '.join(args.samples)}")
    else:
        print("Processing all samples found")
    
    # Create sample entries
    entries = create_sample_entries(
        fastq_dir=args.fastq_dir,
        sample_list=args.samples,
        breed=args.breed,
        center=args.center
    )
    
    if not entries:
        print("\nWarning: No samples found matching criteria!")
        return 1
    
    # Write samplesheet
    write_samplesheet(entries, args.output)
    
    # Print summary
    print(f"\nSummary of samples processed:")
    sample_counts = {}
    for entry in entries:
        sample = entry['sample_name']
        sample_counts[sample] = sample_counts.get(sample, 0) + 1
    
    for sample, count in sorted(sample_counts.items()):
        print(f"  {sample}: {count} read groups")
    
    return 0

if __name__ == "__main__":
    exit(main())
