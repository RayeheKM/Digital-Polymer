#!/bin/bash
# Runs ONE design: Abaqus + extraction of E', E''.  Usage: run_one.sh <jobname> <WORK folder> <BASE folder>
# Called in parallel by xargs from EvaluateAll.m.  Retries once if no result file was produced.
job=$1; WORK=$2; BASE=$3
ABQ=${ABAQUS_CMD:-/var/DassaultSystemes/SIMULIA/Commands/abaqus}
cd "$WORK/$job" || exit 1
for try in 1 2; do
  $ABQ job=$job input=$job.inp interactive ask_delete=OFF > abq_$try.log 2>&1
  $ABQ python "$BASE/ConfigRun_Seed.py" "$PWD/$job.odb" "$PWD/$job.txt" >> abq_$try.log 2>&1
  [ -s "$job.txt" ] && break
  sleep 20
done
# free disk space: keep only the small result file
rm -f $job.odb $job.sim $job.prt $job.sta $job.msg $job.dat $job.com $job.inp *.lck
exit 0
