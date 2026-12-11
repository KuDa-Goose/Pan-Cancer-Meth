#!/usr/bin/perl

use warnings;
use strict;

my $InputFile1=shift;
my $InputFile2=shift;
my $InputSam=shift;
my $InputProbe=shift;
my $OutputFile1=shift;
my $OutputFile2=shift;
my %hash = ();
my %Reads = ();

open(IN3,"$InputSam") || die "Can't open file $InputSam\n";
while(my $Line=<IN3>){
    chomp($Line);
    my @Lines = split/\t/,$Line;
    $Line=~/RG:Z:(\w+)/;
    my $ID=$1;
    $Line=~/MI:Z:(\d+)/;
    my $Number=$1;
    my $UMIID=$ID.":".$Number;
    $hash{$UMIID}.=$Lines[0]."\t";
}

my @UMI = keys %hash;
foreach my $UMI(@UMI){
    my @ID = split/\t/,$hash{$UMI};
    my $IDNumber = scalar(@ID)-1;
    $Reads{$UMI} = $IDNumber;
}


open(OUT,">$OutputFile1");
open(IN,"$InputFile1") || die "Can't open file $InputFile1\n";
while(my $line=<IN>){
    chomp($line);
    my $seq=<IN>;
    chomp($seq);
    <IN>;
    my $qual=<IN>;
    chomp($qual);
    my @line=split/\//,$line;
    my $test = (split/\@/,$line[0])[1];
    my $ID=$line[0]."_".$InputProbe."-".$Reads{$test}."/".$line[1];
    print OUT $ID."\n".$seq."\n"."+"."\n".$qual."\n";
}

open(OUTT,">$OutputFile2");
open(IN2,"$InputFile2") || die "Can't open file $InputFile2\n";
while(my $line=<IN2>){
    chomp($line);
    my $seq=<IN2>;
    chomp($seq);
    <IN2>;
    my $qual=<IN2>;
    chomp($qual);
    my @line=split/\//,$line;
    my $test = (split/\@/,$line[0])[1];
    my $ID=$line[0]."_".$InputProbe."-".$Reads{$test}."/".$line[1];
    print OUTT $ID."\n".$seq."\n"."+"."\n".$qual."\n";
}


close IN;
close IN2;
close IN3;
close OUT;
close OUTT;
