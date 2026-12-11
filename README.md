# PanCancerMeth Pipeline

## Function

The PanCancerMeth pipeline is used to analyze the NGS data (fastq format) generated from Ion Proton platform. It is composed of the following modules:

- (1) Modified to analyze Illumina data flow.

The pipeline is updated to **Version v1.0.0**.

---

## Software

The bioinformatic softwares used in the PanCancerMeth pipeline and their version information:

| Software | Version |
|----------|---------|
| FastQC | v0.11.5 |
| iTools | v0.16 |
| bwa | v0.7.13-r1126 |
| picard | v2.9.4-2 |
| VarScan | v2.3 |
| cutadapt | v1.14 |
| samtools | v1.5 |
| latex | TeX Live 2017 |
| Python | v3.6.0 |
| bowtie2 | v2.3.2 |
| bowtie | v1.1.2 |
| R | v4.4.0 |

---

## Usage

```bash
perl /home/user/script/PanCancerMeth_v1.0.0/Main/PanCancerMeth_v1.0.0.pl \
    -i fq_list \
    -d fastq_dir \
    -b BedFile \
    -t Data \
    [-o output_dir] \
    [-n process_number] \
    [-auto]
```

### Usage description

| Option | Description |
|--------|-------------|
| `-i <file>` | the file name of fastq list to be analyzed (Tab separated):<br>`*_003_R_*.fastq      probe1,probe2,probe3,probe4,probe5`<br>`*_004_R_*.fastq      probe1,probe2,probe3,probe4,probe5` |
| `-d <directory>` | the directory of Fastq files |
| `-o <folder>` | the folder name of output files |
| `-b <bedfile>` | the absolute path of bed file for Ontarget Calculation |
| `-q <Integer>` | `--min-avg-qual` for VarScan |
| `-n <Integer>` | Maximal Parallel running samples |
| `-a <directory>` | the directory of all sample analysis results for analyze |
| `-t <character>` | Time sequencing for machine learning data |
| `-c <boolean>` | do "cutadapt" for Varscan and Probe analysis when `-c` is used; do the Varscan and Probe analysis without "cutadapt" step when `-c` is not used |
| `-autoP <boolean>` | do Probe analysis automatically and skip VarScan analysis and Fusion analysis when `-autoP` is used |
| `-autoV <boolean>` | do Varscan analysis automatically and skip probe analysis and Fusion analysis when `-autoV` is used |
| `-autoF <boolean>` | do Fusion analysis automatically and skip Varscan analysis and Probe analysis when `-autoF` is used |
| `-h/help <boolean>` | Print help information of current pipeline |
