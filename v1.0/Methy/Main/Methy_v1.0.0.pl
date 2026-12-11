#!/usr/bin/perl

use warnings;
use strict;
use Getopt::Long;
use File::Basename;
use Cwd qw(abs_path getcwd);
use POSIX ":sys_wait_h";
use FindBin qw($Bin);
use lib "$Bin/../lib";
use ToolsCfg;

=begin Explanation parameters for softwares and genome files

software:
    fastqc  => "/thinker/net/logs/Softwares/FastQC/fastqc",
    iTools  => "/thinker/dstore/r3data/user2/iTools_Code/iTools",
    bwa     => "/thinker/dstore/r3data/user2/bwa-0.7.13/bwa",
    sortSam => "/thinker/net/logs/Softwares/picard/build/libs/picard.jar",
    buildIndex => "/thinker/net/logs/Softwares/picard/build/libs/picard.jar",
    varscan    => "/thinker/dstore/r3data/user2/VarScan.v2.3.8.jar",
    cutadapt   => "/usr/bin/cutadapt",
    samToFastq => "/thinker/net/logs/Softwares/picard/build/libs/picard.jar"

genome files:
    refFa = "/thinker/dstore/r3data/AnalysisET/Reference/Ubuntu-Congr/hg19_UCSC/genomics/genome.fa";
    bwaIndex="/thinker/dstore/r3data/AnalysisET/Reference/Ubuntu-Congr/hg19_UCSC/BWAindex/genome.fa";
    annoDB = "/thinker/dstore/r3data/user2/humandb/";

Sample label:
    sample="S001";
    group="NGS";
    platform="Ion_Torrent";

=end
=cut

# Initialize softwares and genome files
my %soft   = %ToolsCfg::BioTools;
my %dbFile = %ToolsCfg::geno_lib;
my %label  = %ToolsCfg::MetaInfo;

=doc begin  Interpretation of the script

WorkFlow
    1. FastQC
       Reads_Stat
       Mapping
       Sort_Alignment
       Variant_Calling
       Stat
    2. Cutadapt_probe
       Mapping
       Sort_Alignment
       Extract_Reads
       Comparison_Stat

Sub
    read_List
    VarScan_Shell
    Probe_Shell

=doc end
=cut

##### create Results Directory  #####


my $usage = <<USAGE_end;
Usage:
    perl $0 -i fq_list -d fastq_dir [-o output_dir] [-n process_number] [-t time]
    
        -i <file> the file name of list, which store fq_file names 
        -d <directory>  the directory of Fastq files
        -o <directory>  the directory of output Directory
        -q <Integer Number>  Average quality for VarScan    
        -n <Integer Number>  Maximal Parallel running process for sample
        -a <directory> summary of all sample analysis results
        -t <character> Date for generating machine learning data
        -h/help <boolean>    Print help of current program
        
USAGE_end


##### Get current time for name of result directory #####

my ($sec,$min,$hour,$day,$mon,$year,$wday,$yday,$isdst) = localtime();
my $year_t = $year + 1900;
my $month = $mon + 1;
my $Month = (sprintf "%02d", $month);
print $year_t."-".$Month."-".$day." ".$hour.":".$min.":".$sec."\n";

my %DATA = (
   '01'        =>         'Jan',
   '02'        =>         'Feb',
   '03'        =>         'Mar',
   '04'        =>         'Apr',
   '05'        =>         'May',
   '06'        =>         'Jun',
   '07'        =>         'Jul',
   '08'        =>         'Aug',
   '09'        =>         'Sep',
   '10'        =>         'Oct',
   '11'        =>         'Nov',
   '12'        =>         'Dec',
   );

my $fqList ;
my $DATA = $year_t."_".$DATA{$Month}."_".$day;
my $ODIR;
my $FQ_DIR ;
my $S_Dir = "$Bin/../lib";
my $Bed_Dir = "$Bin/../bed";
my $bed_file;                                      ## add bed option
my $qualAvg = 20; 
my $P_num = 3; 
my %Str=();

my $help           ;

# Get parameters

GetOptions(
    'i|input=s'     => \$fqList,
    'd|fq=s'        => \$FQ_DIR,
    'o|output=s'    => \$ODIR,
    'q|avg_qual=i'  => \$qualAvg,
    'n|num_p=i'     => \$P_num,
    't|time=s'      => \$DATA,
    'h|help'        => \$help );
    
    
die "$usage" unless ($fqList && $FQ_DIR);

if ($help) {
    print $usage;
    exit;
}

##### create Results Directory  ##### 


if (-d $ODIR){
    print "Output Directory has been created, Please use other name.\n";
    exit;
} else {
    mkdir $ODIR;
}

mkdir("$ODIR/Fastq", 0755) or die "Can\'t create directory Fastq, $!";
system("ln -s $FQ_DIR/IonXpress* $ODIR/Fastq");

mkdir("$ODIR/Work_shell", 0755) or die "Can\'t create directory Work_shell, $!";
mkdir("$ODIR/Probe_analysis", 0755) or die "Can\'t create directory Probe_Analysis, $!";

##### Generate file and set work directory #####

system("cp $fqList $ODIR/Work_shell");
chdir("$ODIR/Work_shell");

my $WORK_DIR = abs_path(getcwd);

my $Out_Dir = abs_path("../");

my $P_Dir = abs_path("$Out_Dir/Probe_analysis");
my $FQ = abs_path("$Out_Dir/Fastq");


my %Probes = &get_probe("$Bed_Dir/Probe-information.txt");


my %Sample_Probes = &get_sample($fqList);
my @Sample_Files = keys(%Sample_Probes);

##### Main data processing  #####

&Probe_Shell(@Sample_Files);

if (! -e "PanCancerMeth_Sample_ProbeAnalysis.log"){
    print "Analysis for Probes Start!\n";
    system("perl $S_Dir/Parallel_Run.pl $P_num PRO_ShellList.txt");
    system("touch PanCancerMeth_Sample_ProbeAnalysis.log");
}

print "All sample analysis Done\n";

#### get probe information subroutine ####

sub get_probe{
    my $file=shift;
    my %hash=();

    open(IN,"$file")||die "Can't open the file $file !\n";
    my $line=<IN>;
    while(my $line=<IN>){
        chomp($line);
        my @line=split/\t/,$line;
        my $key=$line[4];
        my $value=$line[8]."\t".$line[0].":".$line[9];
        $hash{$key}=$value;
        $Str{$key}=$line[5];
    }
    close IN;
    return (%hash);
}

sub Probe_Shell{
    open PSH, ">PRO_ShellList.txt" or die "$!";

    foreach my $SP (@_){

        $SP =~ /^IonXpress_S(\d+)[\._]R_\S+\.R1.fastq.gz$/;
        my $Sample = "SampleS".$1;
        my $R3=$1;
        $SP =~ /(IonXpress_.*[\._]R_\S+)\.R1.fastq.gz$/;
        my $R1=$1;

        print PSH "$Sample-PR.sh\n";
        open OUTSH, ">$Sample-PR.sh" or die "$!";

        #make directories for the analysis results

        print OUTSH "mkdir $P_Dir/$Sample\n";
        
        foreach my $E_Probe ( @{ $Sample_Probes{$SP} } ){
            print OUTSH "mkdir $P_Dir/$Sample/bwa_$E_Probe\n";
        }
        my $probe_name_txt = join( "\t", @{ $Sample_Probes{$SP} } );
        print OUTSH "echo $probe_name_txt >$P_Dir/$Sample/$Sample.probe_name.txt \n";
        print OUTSH "echo start pipeline at `date`\n";
        print OUTSH "$soft{cutadapt} -a CTGTCTCTTATACACATCTCCGAGCCCACGAGAC $FQ/$R1.R1.fastq.gz -o $P_Dir/$Sample/cut_$R1.R1.fastq\n";
        print OUTSH "$soft{cutadapt} -a CTGTCTCTTATACACATCTGACGCTGCCGACGA $FQ/$R1.R2.fastq.gz -o $P_Dir/$Sample/cut_$R1.R2.fastq\n";
        ##########################1
        foreach my $E_Probe ( @{ $Sample_Probes{$SP} } ){
            print OUTSH "cd $P_Dir/$Sample\n";
            my $PRE_FN = $R1.$E_Probe;
            

            my @probe_info = split(/\t/, $Probes{$E_Probe});
            my $probe_seq = $probe_info[0];
            my $probe_length = length($probe_seq);
            my $probe_region = $probe_info[1];
            my $Strand = $Str{$E_Probe};
            my $bisref;
            my $meyIndex;
            if($Strand eq "+"){
                $meyIndex = "$dbFile{bisPlusref}/Primer.fasta";
                $bisref = $dbFile{bisPlusref};
            }else{
                $meyIndex = "$dbFile{bisMinusref}/Primer.fasta";
                $bisref = $dbFile{bisMinusref};
            }

            print OUTSH "$soft{cutadapt} --pair-filter=first -g ^$probe_seq --action=none --untrimmed-output /dev/null --untrimmed-paired-output /dev/null -o $PRE_FN.R1.fastq -p $PRE_FN.R2.fastq cut_$R1.R1.fastq cut_$R1.R2.fastq\n";

            print OUTSH "export PATH=/thinker/storage/Software/bowtie2-2.3.2/:\$PATH\n";
            print OUTSH "cd $P_Dir/$Sample/bwa_$E_Probe\n";
            print OUTSH "cp $P_Dir/$Sample/$PRE_FN.R1.fastq $P_Dir/$Sample/bwa_$E_Probe\n";
            print OUTSH "cp $P_Dir/$Sample/$PRE_FN.R2.fastq $P_Dir/$Sample/bwa_$E_Probe\n";
            print OUTSH "perl $S_Dir/Get_UMI.pl $P_Dir/$Sample/bwa_$E_Probe/$PRE_FN.R2.fastq $P_Dir/$Sample/bwa_$E_Probe/$PRE_FN.R1.fastq $P_Dir/$Sample/bwa_$E_Probe/$PRE_FN.umi.R2.fastq $P_Dir/$Sample/bwa_$E_Probe/$PRE_FN.umi.R1.fastq\n";

	    print OUTSH "$soft{bismark} --bowtie2 -n 1 -l 20 --local --parallel 8 --non_directional $bisref -1 $P_Dir/$Sample/bwa_$E_Probe/$PRE_FN.umi.R1.fastq -2 $P_Dir/$Sample/bwa_$E_Probe/$PRE_FN.umi.R2.fastq\n";

	    print OUTSH "samtools view -h $P_Dir/$Sample/bwa_$E_Probe/$PRE_FN.umi.R1_bismark_bt2_pe.bam > $P_Dir/$Sample/bwa_$E_Probe/$PRE_FN.sam\n";
            print OUTSH "java -jar $soft{sortSam} SortSam INPUT=$P_Dir/$Sample/bwa_$E_Probe/$PRE_FN.sam  OUTPUT=$P_Dir/$Sample/bwa_$E_Probe/$PRE_FN.sorted.sam SORT_ORDER=coordinate\n";
            print OUTSH "samtools view -bS $P_Dir/$Sample/bwa_$E_Probe/$PRE_FN.sorted.sam > $P_Dir/$Sample/bwa_$E_Probe/$PRE_FN.sorted.bam\n";
            
            
            print OUTSH "java -jar $soft{buildIndex} BuildBamIndex I=$P_Dir/$Sample/bwa_$E_Probe/$PRE_FN.sorted.bam\n";

            my $RS3="S".$R3."$E_Probe";
            #############################################################################################
            print OUTSH "samtools view -b $P_Dir/$Sample/bwa_$E_Probe/$PRE_FN.sorted.bam $probe_region > $PRE_FN.ontarget.sorted.bam\n";
            print OUTSH "java -jar $soft{samToFastq} SamToFastq I=$P_Dir/$Sample/bwa_$E_Probe/$PRE_FN.ontarget.sorted.bam F=$PRE_FN.ontarget.sorted.R1.fastq F2=$PRE_FN.ontarget.sorted.R2.fastq\n";
            ########remove SelfLink
            print OUTSH "perl $S_Dir/Remove_SelfLink.pl $PRE_FN.ontarget.sorted.R1.fastq $PRE_FN.ontarget.sorted.R2.fastq $probe_length $PRE_FN.Ontarget.sorted.R1.fastq $PRE_FN.SelfLink.R1.fastq $PRE_FN.Ontarget.sorted.R2.fastq $PRE_FN.SelfLink.R2.fastq\n";

            print OUTSH "java -Xmx8G -jar $soft{picard} FastqToSam FASTQ=$PRE_FN.Ontarget.sorted.R1.fastq FASTQ2=$PRE_FN.Ontarget.sorted.R2.fastq OUTPUT=$PRE_FN.uBAM READ_GROUP_NAME=test SAMPLE_NAME=$Sample LIBRARY_NAME=test PLATFORM_UNIT=NavoSeq PLATFORM=illumina RUN_DATE=`date --iso-8601=seconds`\n";
            print OUTSH "java -jar $soft{fgbio} ExtractUmisFromBam --input=$PRE_FN.uBAM --output=$PRE_FN.umi.uBAM --read-structure=15M+T 1M+T --single-tag=RX --molecular-index-tags=ZA ZB\n";
	    print OUTSH "java -jar $soft{picard} SortSam I=$PRE_FN.umi.uBAM O=$PRE_FN.umi.sorted.uBAM SORT_ORDER=queryname\n";
	    print OUTSH "java -jar $soft{picard} SamToFastq I=$PRE_FN.umi.uBAM F=$PRE_FN.umi.uBAM.R1.fastq F2=$PRE_FN.umi.uBAM.R2.fastq\n";
	    print OUTSH "$soft{bismark} --bowtie2 -n 1 -l 20 --local --parallel 8 --non_directional $bisref -1 $PRE_FN.umi.uBAM.R1.fastq -2 $PRE_FN.umi.uBAM.R2.fastq\n";
            print OUTSH "samtools view -h $PRE_FN.umi.uBAM.R1_bismark_bt2_pe.bam > $PRE_FN.umi.uBAM.R1_bismark_bt2_pe.sam\n";
	    print OUTSH "python $S_Dir/ChangFastqID.py $PRE_FN.umi.uBAM.R1_bismark_bt2_pe.sam $PRE_FN.umi.uBAM_bismark_bt2_pe.sam\n";
            print OUTSH "samtools view -b $PRE_FN.umi.uBAM_bismark_bt2_pe.sam > $PRE_FN.umi.uBAM_bismark_bt2_pe.bam\n";
	    print OUTSH "java -jar $soft{picard} SortSam I=$PRE_FN.umi.uBAM_bismark_bt2_pe.bam O=$PRE_FN.umi.uBAM_bismark_bt2_pe.sorted.bam SORT_ORDER=queryname\n";

            print OUTSH "java -Xmx8G -jar $soft{picard} MergeBamAlignment R=$meyIndex UNMAPPED_BAM=$PRE_FN.umi.sorted.uBAM ALIGNED_BAM=$PRE_FN.umi.uBAM_bismark_bt2_pe.sorted.bam O=$PRE_FN.umi.merged.bam CREATE_INDEX=true MAX_GAPS=-1 ALIGNER_PROPER_PAIR_FLAGS=true VALIDATION_STRINGENCY=SILENT SO=queryname ATTRIBUTES_TO_RETAIN=XS MIN_UNCLIPPED_BASES=0 UNMAP_CONTAMINANT_READS=true CLIP_ADAPTERS=false CLIP_OVERLAPPING_READS=false\n";
	    print OUTSH "samtools view -h $PRE_FN.umi.merged.bam > $PRE_FN.umi.merged.sam\n";
	    print OUTSH "python $S_Dir/check_CIGAR_length.py $PRE_FN.umi.merged.sam > $PRE_FN.umi.merged.new.sam\n";
	    print OUTSH "samtools view -@ 6 -bS $PRE_FN.umi.merged.new.sam | samtools sort -@ 6 > $PRE_FN.umi.merged.sorted.BAM\n";
            print OUTSH "java -jar $soft{fgbio} GroupReadsByUmi --input=$PRE_FN.umi.merged.sorted.BAM --output=$PRE_FN.umi.group.BAM --strategy=Identity --min-map-q=0 --edits=0 --raw-tag=RX\n";
            print OUTSH "samtools view $PRE_FN.umi.group.BAM > $PRE_FN.umi.group.sam\n";
            print OUTSH "java -jar $soft{fgbio} CallMolecularConsensusReads --min-reads=1 --min-input-base-quality=10 --input=$PRE_FN.umi.group.BAM --output=$PRE_FN.consensus.uBAM\n";
	    print OUTSH "java -jar $soft{picard} SortSam I=$PRE_FN.consensus.uBAM O=$PRE_FN.consensus.sorted.uBAM SORT_ORDER=queryname\n";

	    print OUTSH "java -jar $soft{picard} SamToFastq I=$PRE_FN.consensus.uBAM F=$PRE_FN.consensus.uBAM.R1.fastq F2=$PRE_FN.consensus.uBAM.R2.fastq\n";
	    print OUTSH "$soft{bismark} --bowtie2 -n 1 -l 20 --local --parallel 8 --non_directional $bisref -1 $PRE_FN.consensus.uBAM.R1.fastq -2 $PRE_FN.consensus.uBAM.R2.fastq\n";
	    print OUTSH "samtools view -h $PRE_FN.consensus.uBAM.R1_bismark_bt2_pe.bam > $PRE_FN.consensus.uBAM.R1_bismark_bt2_pe.sam\n";
            print OUTSH "python $S_Dir/ChangFastqID.py $PRE_FN.consensus.uBAM.R1_bismark_bt2_pe.sam $PRE_FN.consensus_bismark_bt2_pe.sam\n";
	    print OUTSH "samtools view -b $PRE_FN.consensus_bismark_bt2_pe.sam >$PRE_FN.consensus_bismark_bt2_pe.bam\n";

	    print OUTSH "java -jar $soft{picard} SortSam I=$PRE_FN.consensus_bismark_bt2_pe.bam O=$PRE_FN.consensus_bismark_bt2_pe.sorted.bam SORT_ORDER=queryname\n";
            print OUTSH "java -Xmx8G -jar $soft{picard} MergeBamAlignment R=$meyIndex UNMAPPED_BAM=$PRE_FN.consensus.sorted.uBAM ALIGNED_BAM=$PRE_FN.consensus_bismark_bt2_pe.sorted.bam O=$PRE_FN.consensus.merge.BAM CREATE_INDEX=true MAX_GAPS=-1 ALIGNER_PROPER_PAIR_FLAGS=true VALIDATION_STRINGENCY=SILENT SO=queryname ATTRIBUTES_TO_RETAIN=XS MIN_UNCLIPPED_BASES=0 UNMAP_CONTAMINANT_READS=true CLIP_ADAPTERS=false CLIP_OVERLAPPING_READS=false\n";

	    print OUTSH "samtools view -h $PRE_FN.consensus.merge.BAM >$PRE_FN.consensus.merge.sam\n";
	    print OUTSH "python $S_Dir/check_CIGAR_length.py $PRE_FN.consensus.merge.sam > $PRE_FN.consensus.merge.new.sam\n";
	    print OUTSH "samtools view -@ 6 -bS $PRE_FN.consensus.merge.new.sam| samtools sort -@ 6 > $PRE_FN.consensus.merge.sorted.bam\n";
            print OUTSH "java -jar $soft{fgbio} FilterConsensusReads --input=$PRE_FN.consensus.merge.sorted.bam --output=$PRE_FN.consensus.merge.filter.BAM --ref=$meyIndex --min-reads=1 --max-read-error-rate=0.05 --max-base-error-rate=0.1 --min-base-quality=10 --max-no-call-fraction=0.20\n";
            print OUTSH "java -jar $soft{fgbio} ClipBam --input=$PRE_FN.consensus.merge.filter.BAM --output=$PRE_FN.consensus.merge.filter.clip.BAM --ref=$meyIndex --clip-overlapping-reads=true\n";

            ######################Varscan call variant
            print OUTSH "samtools depth -d 2147483647 $PRE_FN.consensus.merge.filter.clip.BAM > $PRE_FN.deep\n";
            print OUTSH "samtools mpileup -A -d 1000000 -B -Q 0 -f $meyIndex $PRE_FN.consensus.merge.filter.clip.BAM > $PRE_FN.sorted.mpileup\n";
            print OUTSH "java -jar $soft{varscan} pileup2snp $PRE_FN.sorted.mpileup --min-coverage 0 --min-reads2 2 --min-avg-qual $qualAvg -min-var-freq 0 --min-freq-for-hom 0.00001 --p-value 1 --strand-filter 2 --output-vcf 1 > $PRE_FN.sorted_pileup.snp.vcf\n";
            print OUTSH "java -jar $soft{varscan} pileup2indel $PRE_FN.sorted.mpileup --min-coverage 0 --min-reads2 1 --min-avg-qual $qualAvg -min-var-freq 0 --min-freq-for-hom 0.00001 --p-value 1 --strand-filter 2 --output-vcf 1 > $PRE_FN.sorted_pileup.indel.vcf\n";
            print OUTSH "perl $S_Dir/Methyl_SNV_Del.pl $PRE_FN.sorted_pileup.snp.vcf $PRE_FN.sorted_pileup.indel.vcf $PRE_FN.deep $S_Dir/Methyl_SNV_InDel.txt S$R3 $PRE_FN.Varscan.xls\n";

        }
        ##############################################################################################
        print OUTSH "echo end pipeline at `date` \n";

        close OUTSH;
    }
    close PSH;
}

sub get_sample{
    my $listFile = shift;
    my %Sample_h = ();

    my $s_name;
    open(LISTF , "<", $listFile) or die "Error: Open file: $listFile error !\n $!\n";
    while (<LISTF>){
    chomp;
    $s_name = (split/\t/, $_)[0];
    my @s_probes = (split/,/, (split/\t/, $_)[1]);
    $Sample_h{$s_name} = \@s_probes;
    }
    close LISTF;
    return (%Sample_h);
}
    
#Rscript 1_22Chromosome.R  have been changed to Chromosome_dep.R
#Perl script 1.pl have been changed to Reads_corr_Probes.pl

my ($Sec,$Min,$Hour,$Day,$Mon,$Year,$Wday,$Yday,$Isdst) = localtime();
my $Year_t = $Year + 1900;
my $MONTH = $Mon + 1;
my $Months = (sprintf "%02d", $MONTH);
print $Year_t."-".$Months."-".$Day." ".$Hour.":".$Min.":".$Sec."\n";


