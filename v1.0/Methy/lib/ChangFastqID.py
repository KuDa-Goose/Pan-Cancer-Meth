#!/usr/bin/env python
# -*- coding: UTF-8 -*-

import os
import sys
import subprocess
from collections import defaultdict


def Analysis_Sam(InFile, OutFile):

    InF = open(InFile, 'r')
    OutF = open(OutFile, 'w')
    
    for line in InF:
        if line.startswith("@"):
            OutF.write(line)
        else:
            lines = line.strip().split("\t")
            Info = line.strip().split("\t", 1)[1]
            ID = lines[0].split("/")[0]
            OutF.write(ID + "\t" + Info + "\n")


InputFile = sys.argv[1]
OutputFile = sys.argv[2]
Analysis_Sam(InputFile, OutputFile)
