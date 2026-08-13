#!/bin/bash
# Make sure this is bash

CSV_FILE="case_data.csv"
PARAMS_FILE="temp"
RESULTS_FILE="results.csv"

clear

cp params.Orig params

# Remove existing files to ensure a clean state
rm -f ./system/dsf_cavity/fvOptions
rm -f ./system/gap_O/fvOptions
rm -f ./system/gap_I/fvOptions

rm -rf logs_Case*

# Retrieve the model types from your params file
turbulenceModelCavity=$(foamDictionary "params" -entry "turbulenceTypeCavity" -value)
turbulenceModelGap=$(foamDictionary "params" -entry "turbulenceTypeGap" -value)

if [[ "$turbulenceModelCavity" == "RAS" ]]; then
    echo "Applying fvOptions to dsf_cavity (RAS mode)"
    cp ./utilities/fvOptions_dsf_cavity ./system/dsf_cavity/fvOptions
fi

if [[ "$turbulenceModelGap" == "RAS" ]]; then
    echo "Applying fvOptions to gaps (RAS mode)"
    cp ./utilities/fvOptions_gap_O ./system/gap_O/fvOptions
    cp ./utilities/fvOptions_gap_I ./system/gap_I/fvOptions
fi

echo "b,T0,T11,T22,T31,T42,q11,q22,q31,q42" > $RESULTS_FILE
case_num=1
# Use a specific file descriptor (9) to prevent mpirun from eating the CSV rows
exec 9< <(sed 1d "$CSV_FILE") # | head -n 3) # to read 4th line write sed 1,4d ....

while IFS=',' read -r b db_val T0 Qg_O1 Qg_O2 Qg_I1 Qg_I2 hIn hOut TIn <&9; do
    echo "---------------------------------------"
    echo "Running Case: b=$b T0=$T0"
    echo "---------------------------------------"
    
    CASE_ID="Case_${case_num}"

    foamDictionary "$PARAMS_FILE" -entry "b"      -set "$b"
    foamDictionary "$PARAMS_FILE" -entry "db_val" -set "$db_val"
    foamDictionary "$PARAMS_FILE" -entry "T0"     -set "$T0"
    foamDictionary "$PARAMS_FILE" -entry "Qg_O1"  -set "$Qg_O1"
    foamDictionary "$PARAMS_FILE" -entry "Qg_O2"  -set "$Qg_O2"
    foamDictionary "$PARAMS_FILE" -entry "Qg_I1"  -set "$Qg_I1"
    foamDictionary "$PARAMS_FILE" -entry "Qg_I2"  -set "$Qg_I2"
    foamDictionary "$PARAMS_FILE" -entry "hIn"    -set "$hIn"
    foamDictionary "$PARAMS_FILE" -entry "hOut"   -set "$hOut"
    foamDictionary "$PARAMS_FILE" -entry "TIn"    -set "$TIn"

    foamDictionary params.Orig > params
    
    # removing the old log files
    rm -rf "logs_${CASE_ID}/postProcessing"

    # Run the case
    ./runCase.sh -case "$CASE_ID" -mesh y

    DATA_PATH="logs_${CASE_ID}/postProcessing"

    # Extract Temperature Data
    T_11=$(tail -n 1 ${DATA_PATH}/glass_O1/T_11/*/surfaceFieldValue.dat 2>/dev/null | awk '{print $2}')
    T_22=$(tail -n 1 ${DATA_PATH}/glass_O2/T_22/*/surfaceFieldValue.dat 2>/dev/null | awk '{print $2}')
    T_31=$(tail -n 1 ${DATA_PATH}/glass_I1/T_31/*/surfaceFieldValue.dat 2>/dev/null | awk '{print $2}')
    T_42=$(tail -n 1 ${DATA_PATH}/glass_I2/T_42/*/surfaceFieldValue.dat 2>/dev/null | awk '{print $2}')

    # Extract Heat Flux Data (Using Column 5 for the Integral/Total Flux)
    # Note: $5 is usually the Integral, $3 is Min, $4 is Max.
    q_11=$(tail -n 1 ${DATA_PATH}/glass_O1/q_11/*/wallHeatFlux.dat 2>/dev/null | awk '{print $5/2.8}')
    q_22=$(tail -n 1 ${DATA_PATH}/glass_O2/q_22/*/wallHeatFlux.dat 2>/dev/null | awk '{print $5/2.8}')
    q_31=$(tail -n 1 ${DATA_PATH}/glass_I1/q_31/*/wallHeatFlux.dat 2>/dev/null | awk '{print $5/2.8}')
    q_42=$(tail -n 1 ${DATA_PATH}/glass_I2/q_42/*/wallHeatFlux.dat 2>/dev/null | awk '{print $5/2.8}')

    # Append to Results File
    echo "$b,$T0,${T_11:-NaN},${T_22:-NaN},${T_31:-NaN},${T_42:-NaN},${q_11:-NaN},${q_22:-NaN},${q_31:-NaN},${q_42:-NaN}" >> $RESULTS_FILE

    # plotting convergence plots
    CASE_PLOT_DIR="plots/${CASE_ID}"
    DATA_DIR="logs_${CASE_ID}/postProcessing"

    mkdir -p "$CASE_PLOT_DIR"

    gnuplot -e "DIR='$CASE_PLOT_DIR'; DATA_DIR='$DATA_DIR'" plots.gp

    if ls -d processor* 1>/dev/null 2>&1; then
        echo "Moving processor directories to logs_${CASE_ID}..."
        mv processor* "logs_${CASE_ID}/"
    fi

    ((case_num++))

done

exec 9<&- # Close descriptor 9