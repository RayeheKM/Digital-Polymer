"""Extract viscoelastic response from an Abaqus ODB to a TSV file.

This is YOUR ConfigRun.py, with the homogenization lines left exactly as they were
(sum of the real and imaginary S11 over all integration-point values divided by the sum of the real E11).
The only change is that the ODB path and the output path are command-line arguments, so that the
graded-temperature jobs can use any file name.

Usage:  abaqus python ConfigRun_Gradient.py <job>.odb <job>_homogenized.txt
"""
import sys
from odbAccess import openOdb

MyOdbAdress = str(sys.argv[-2])
MyText = str(sys.argv[-1])

MyOdb = openOdb(MyOdbAdress)
MyStep = MyOdb.steps['Step-1']

# Finding the number of elements in ODB file (kept from the original, not used further)
MyPart = MyOdb.rootAssembly.instances["PART-1-1"]
EleNum = len(MyPart.elements)

with open(MyText, 'w') as file:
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
            sum_R_Sxx = sum_R_Sxx + stress.data[0]
            sum_I_Sxx = sum_I_Sxx + stress.conjugateData[0]
        for strain in MyStrain.values:
            sum_R_Epxx = sum_R_Epxx + strain.data[0]

        StorageExx = sum_R_Sxx / sum_R_Epxx
        LossExx = sum_I_Sxx / sum_R_Epxx

        file.write('{}\t{}\t{}\n'.format(frequency, StorageExx, LossExx))

MyOdb.close()
