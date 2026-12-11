#!/usr/bin/perl

use strict;
use warnings;

my $in=shift;
my $in2=shift;
my $deep=shift;
my $in3=shift;
my $Sample=shift;
my $out=shift;
my %snp=();
my %indel=();
my %deep=();

open(IN, "$in") || die "Can't open file $in\n";
while(my $Line=<IN>){
    chomp($Line);
    my @Lines = split/\t/,$Line;
    if($Lines[0]=~/^Chrom/){
        next;
    }else{
        $snp{$Lines[0]."\t".$Lines[1]."\t".$Lines[2]."\t".$Lines[3]} = $Lines[5]."\t".$Lines[6];
    }
}
close IN;

open(IN2, "$in2") || die "Can't open file $in2\n";
while(my $line=<IN2>){
    chomp($line);
    my @lines = split/\t/,$line;
    if($lines[0]=~/^Chrom/){
        next;
    }else{
        my $MutBase = (split/\//,$lines[3])[0];
        $indel{$lines[0]."\t".$lines[1]."\t".$lines[2]."\t".$MutBase} = $lines[4]."\t".$lines[5]."\t".$lines[6];
    }
}

close IN2;


open(IN3, "$deep") ||  die "Can't open file $deep\n";
while(my $Deep=<IN3>){
    chomp($Deep);
    my @Deep=split/\t/,$Deep;
    $deep{$Deep[0]."\t".$Deep[1]} = $Deep[2];
}
close IN3;

open(OUTSH, ">$out");
print OUTSH "Sample\tChr\tPos\tRefBase\tMutBase\tRef\tMut\tAF\tVarName\n";
open(IN4, "$in3") || die "Can't open file $in3\n";
while(my $Mut=<IN4>){
    chomp($Mut);
    my @Muts = split/\t/,$Mut;
    if($Muts[4]=~/^[+|-]/){
        my $MutInfo = $Muts[0]."\t".$Muts[1]."\t".$Muts[3]."\t".$Muts[4];
        foreach my $info(keys %indel){
            my @infos = split/\t/,$info;
            if(($infos[0] eq $Muts[0]) && (int($infos[1]) >= (int($Muts[1])-5)) && (int($infos[1] <= (int($Muts[2])+5))) && (length($infos[3]) >= 5)){
                print OUTSH $Sample."\t".$infos[0]."\t".$infos[1]."\t".$infos[2]."\t"."'".$infos[3]."\t".$indel{$info}."\t".$Muts[5]."\n";
            }
        }
    }else{
        my $MutInfo = $Muts[0]."\t".$Muts[1]."\t".$Muts[3]."\t".$Muts[4];
        if(exists $snp{$MutInfo}){
            print OUTSH $Sample."\t".$MutInfo."\t".$deep{$Muts[0]."\t".$Muts[1]}."\t".$snp{$MutInfo}."\t".$Muts[5]."\n";
        }else{
            print OUTSH $Sample."\t".$MutInfo."\t".$deep{$Muts[0]."\t".$Muts[1]}."\t"."0"."\t"."0"."\t".$Muts[5]."\n";
        }
    }
}

close IN4;
close OUTSH;



