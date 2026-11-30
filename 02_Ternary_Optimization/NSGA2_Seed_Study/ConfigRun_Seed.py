"""Homogenization for one NSGA-II candidate (same ratio-of-sums as your ConfigRun.py, S11/E11).
Usage: abaqus python ConfigRun_Seed.py <job>.odb <job>.txt
"""
import sys
from odbAccess import openOdb

MyOdbAdress = str(sys.argv[-2])
MyText = str(sys.argv[-1])

MyOdb = openOdb(MyOdbAdress)
MyStep = MyOdb.steps['Step-1']

with open(MyText, 'w') as file:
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
        file.write('{}\t{}\t{}\n'.format(frequency, sum_R_Sxx / sum_R_Epxx, sum_I_Sxx / sum_R_Epxx))
MyOdb.close()
