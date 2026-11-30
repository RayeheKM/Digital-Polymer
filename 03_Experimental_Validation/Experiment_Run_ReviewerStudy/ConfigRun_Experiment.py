"""Homogenization for the experiment models (loading in Y -> S22/E22; same ratio of sums as your ConfigRun.py).
Usage: abaqus python ConfigRun_Experiment.py <job>.odb <out>.txt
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
            sum_R_Sxx = sum_R_Sxx + stress.data[1]
            sum_I_Sxx = sum_I_Sxx + stress.conjugateData[1]
        for strain in MyStrain.values:
            sum_R_Epxx = sum_R_Epxx + strain.data[1]

        StorageExx = sum_R_Sxx / sum_R_Epxx
        LossExx = sum_I_Sxx / sum_R_Epxx

        file.write('{}\t{}\t{}\n'.format(frequency, StorageExx, LossExx))

MyOdb.close()
