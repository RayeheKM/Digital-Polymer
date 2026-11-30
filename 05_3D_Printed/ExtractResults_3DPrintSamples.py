"""Extract viscoelastic response from abaqus output ODB to TSV"""
import os
import sys
import numpy as np
from odbAccess import openOdb

# Usage: python extract_viscoelastic_from_odb.py odb_path modelingtype UseServer
odb_path = str(sys.argv[-2])
UseServer = str(sys.argv[-1])

# Extract the base name (without extension) for output file naming
base_name = os.path.splitext(os.path.basename(odb_path))[0]

if UseServer == '0':
    # Example output: C:/Users/BrinsonLab/Desktop/DigitalMetamaterial/Codes/modelingtype_basename.txt
    output_txt = os.path.join(
        'C:\\Users\\BrinsonLab\\Desktop\\DigitalMetamaterial\\Codes',
        f"{base_name}.txt"
    )
else:
    output_txt = os.path.join(
        '/home/rkm41/DigitalMetamaterial',
        f"{base_name}.txt"
    )

print(f"Opening ODB: {odb_path}")
MyOdb = openOdb(odb_path)
MyStep = MyOdb.steps['Step-1']

# Finding the number of elements in ODB file
MyPart = MyOdb.rootAssembly.instances["PART-1-1"]
EleNum = len(MyPart.elements)

with open(output_txt, 'w') as file:
    # Write the header row
    file.write('Frequency\tStorage\tLoss\n')

    for frame in MyStep.frames:
        frequency = frame.frameValue
        if frequency == 0:
            continue

        MyStress = frame.fieldOutputs['S']
        MyStrain = frame.fieldOutputs['E']

        sum_R_Sxx = sum_I_Sxx = sum_R_Epxx = 0

        for stress in MyStress.values:
            sum_R_Sxx += stress.data[0]
            sum_I_Sxx += stress.conjugateData[0]
        for strain in MyStrain.values:
            sum_R_Epxx += strain.data[0]

        StorageExx = sum_R_Sxx / sum_R_Epxx
        LossExx = sum_I_Sxx / sum_R_Epxx

        file.write('{}\t{}\t{}\n'.format(frequency, StorageExx, LossExx))

print(f"Wrote viscoelastic data to {output_txt}")
