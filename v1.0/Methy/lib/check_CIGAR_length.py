

import re
import sys


samfile = sys.argv[1]


patNum = re.compile(r"(\d+)[M|S|I]")

## test file : filtered_bismark1.sam

rName = set()

fh = open( samfile, 'r')
for line in fh:
    if line.startswith("@"):
        continue
    else:
        x = line.rstrip().split('\t')
        CigarN_List = re.findall(patNum, x[5])
                #CigarN_List = re.findall(patNum, x[5], re.I)

        if CigarN_List != []:
            intL = [int(i) for i in CigarN_List]

            read_Len = len(x[9])

            if read_Len != sum(intL):
                rName.add(x[0])

fh.close()

## re open SAM and output Reads
handleS1 = open(samfile, 'r')
for line in handleS1:
    if line.startswith("@"):
        print("{0}".format(line.rstrip()))
    else:
        xx = line.rstrip().split('\t')
        if xx[0] not in rName:
            print('{0}'.format(line.rstrip()))
handleS1.close()






