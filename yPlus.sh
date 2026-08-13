#!/bin/bash
cd "${0%/*}" || exit                                # Run from this directory
. ${WM_PROJECT_DIR:?}/bin/tools/RunFunctions        # Tutorial run functions
#-----------

regions="dsf_cavity gap_O gap_I glass_O1 glass_O2 glass_I1 glass_I2"

rm log.postProcess*

for reg in $regions; do
    runParallel -s "$reg" $(getApplication) -postProcess -func yPlus -region $reg 
done