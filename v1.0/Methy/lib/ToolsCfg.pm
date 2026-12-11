#!/usr/bin/perl
package ToolsCfg;
use warnings;
use strict;

our %geno_lib = (
    bisMinusref  => "/data/Projects/Reference/Methyl_Var/Bismark/Minus/",
    bisPlusref => "/data/Projects/Reference/Methyl_Var/Bismark/Plus/",
    #annoDB  => "/data/user2/humandb/"
);

our %BioTools = (
    fastqc  => "/data/Projects/Software/FastQC/fastqc",
    iTools  => "/data/Projects/Software/iTools_Code/iTools",
    bwa     => "/data/Projects/Software/bwa-0.7.13/bwa",
    sortSam => "/data/Projects/Software/picard/build/libs/picard.jar",
    buildIndex => "/data/Projects/Software/picard/build/libs/picard.jar",
    picard     => "/data/Projects/Software/picard/build/libs/picard.jar",
    varscan    => "/data/Projects/Software/VarScan.v2.3.8.jar",
    cutadapt   => "/home/user/anaconda3/bin/cutadapt",
    samToFastq => "/data/Projects/Software/picard/build/libs/picard.jar",
    fastp      => "/data/Projects/Software/fastp",
    fgbio      => "/data/Projects/Software/fgbio/fgbio-1.0.0.jar",
    twoBitToFa => "/data/Projects/Software/twoBitToFa",
    bismark    => "/data/Projects/Software/Bismark-0.22.0/bismark"

);

our %MetaInfo = (
    sample     =>"S001",
    group      =>"NGS",
    platform   =>"Illumina"
);
