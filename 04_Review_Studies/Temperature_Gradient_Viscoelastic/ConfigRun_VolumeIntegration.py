"""Volume-integrating adaptation of the user's ConfigRun.py.

Usage:
  abaqus python ConfigRun_VolumeIntegration.py input.odb output.txt target_frequency

The output retains the original three-column TSV interface:
  Frequency    Storage    Loss

For each C3D8R integration point:
  dV_ip = abs(det(J_center)) * 8
and then:
  <Sxx*> = sum(Sxx*_ip*dV_ip)/sum(dV_ip)
  <Exx*> = sum(Exx*_ip*dV_ip)/sum(dV_ip)
  Eeff* = <Sxx*>/<Exx*>

Storage = real(Eeff*); Loss = abs(imag(Eeff*)).
This is numerical volume integration, not an arithmetic average of IP values.
"""

from odbAccess import openOdb
import sys
import os

SIGNS = (
    (-1.0, -1.0, -1.0),
    ( 1.0, -1.0, -1.0),
    ( 1.0,  1.0, -1.0),
    (-1.0,  1.0, -1.0),
    (-1.0, -1.0,  1.0),
    ( 1.0, -1.0,  1.0),
    ( 1.0,  1.0,  1.0),
    (-1.0,  1.0,  1.0)
)

def det3(a):
    return (
        a[0][0]*(a[1][1]*a[2][2]-a[1][2]*a[2][1])
        - a[0][1]*(a[1][0]*a[2][2]-a[1][2]*a[2][0])
        + a[0][2]*(a[1][0]*a[2][1]-a[1][1]*a[2][0])
    )

def c3d8r_dv(element, instance):
    if len(element.connectivity) != 8:
        raise RuntimeError('Element %d does not have 8 nodes.' % element.label)

    xyz = []
    for label in element.connectivity:
        xyz.append(instance.getNodeFromLabel(label).coordinates)

    # J[a][b] = dx_a / d(xi_b), evaluated at xi=eta=zeta=0.
    J = [[0.0, 0.0, 0.0] for _ in range(3)]
    for n in range(8):
        sx, sy, sz = SIGNS[n]
        derivs = (sx/8.0, sy/8.0, sz/8.0)
        for a in range(3):
            for b in range(3):
                J[a][b] += xyz[n][a] * derivs[b]

    # C3D8R uses one reduced point with the 2x2x2 product weight = 8.
    return 8.0 * abs(det3(J))

def key_of(v):
    try:
        inst = v.instance.name
    except:
        inst = ''
    return (inst, getattr(v, 'elementLabel', -1),
            getattr(v, 'integrationPoint', -1))

def complex_component(v, component):
    re = v.data[component]
    im = 0.0
    try:
        im = v.conjugateData[component]
    except:
        im = 0.0
    return complex(re, im)

def main():
    if len(sys.argv) < 4:
        raise RuntimeError(
            'Usage: abaqus python ConfigRun_VolumeIntegration.py '
            'input.odb output.txt target_frequency')

    odb_path = os.path.abspath(sys.argv[-3])
    txt_path = os.path.abspath(sys.argv[-2])
    target_frequency = float(sys.argv[-1])

    odb = openOdb(odb_path, readOnly=True)
    try:
        step = odb.steps['Step-1']
        frames = []
        for frame in step.frames:
            f = float(frame.frameValue)
            if f > 0:
                frames.append((abs(f-target_frequency), f, frame))
        if not frames:
            raise RuntimeError('No positive-frequency frame found in Step-1.')
        frames.sort(key=lambda q: q[0])
        _, frequency, frame = frames[0]

        if 'S' not in frame.fieldOutputs or 'E' not in frame.fieldOutputs:
            raise RuntimeError('ODB is missing S or E field output.')

        s_map = {}
        e_map = {}
        for v in frame.fieldOutputs['S'].values:
            s_map[key_of(v)] = v
        for v in frame.fieldOutputs['E'].values:
            e_map[key_of(v)] = v

        if not s_map or set(s_map.keys()) != set(e_map.keys()):
            raise RuntimeError('S and E integration-point records are empty or mismatched.')

        instances = odb.rootAssembly.instances
        elem_lookup = {}
        for inst_name, inst in instances.items():
            for elem in inst.elements:
                elem_lookup[(inst_name, elem.label)] = (elem, inst)

        int_s = 0.0 + 0.0j
        int_e = 0.0 + 0.0j
        total_v = 0.0
        n_ip = 0
        element_volumes = {}

        for key in s_map:
            inst_name, elem_label, ip = key
            pair = (inst_name, elem_label)
            if pair not in elem_lookup:
                raise RuntimeError('Cannot find ODB element %s.' % str(pair))
            elem, inst = elem_lookup[pair]
            if elem.type.upper() != 'C3D8R':
                raise RuntimeError(
                    'This volume quadrature implementation expects C3D8R; '
                    'element %d is %s.' % (elem_label, elem.type))
            if pair not in element_volumes:
                element_volumes[pair] = c3d8r_dv(elem, inst)
            dV = element_volumes[pair]
            if dV <= 0:
                raise RuntimeError('Non-positive integration volume at %s.' % str(pair))

            int_s += complex_component(s_map[key], 0) * dV
            int_e += complex_component(e_map[key], 0) * dV
            total_v += dV
            n_ip += 1

        if total_v <= 0 or n_ip == 0:
            raise RuntimeError('No valid volume integration points were found.')

        avg_s = int_s / total_v
        avg_e = int_e / total_v
        if abs(avg_e) < 1e-30:
            raise RuntimeError('Volume-averaged complex axial strain is zero.')

        e_eff = avg_s / avg_e
        storage = e_eff.real
        loss = abs(e_eff.imag)
        if abs(storage) < 1e-30:
            raise RuntimeError('Effective storage modulus is zero.')

        with open(txt_path, 'w') as out:
            out.write('Frequency\tStorage\tLoss\n')
            out.write('%.12g\t%.12g\t%.12g\n' %
                      (frequency, storage, loss))

        print('Frequency = %.8g Hz' % frequency)
        print('Integrated volume = %.12g m^3' % total_v)
        print('Volume-averaged complex stress = %s Pa' % str(avg_s))
        print('Volume-averaged complex strain = %s' % str(avg_e))
        print('Storage = %.12g Pa' % storage)
        print('Loss = %.12g Pa' % loss)
        print('tan(delta) = %.12g' % (loss/abs(storage)))
        print('Integration points = %d' % n_ip)
    finally:
        odb.close()

if __name__ == '__main__':
    main()
