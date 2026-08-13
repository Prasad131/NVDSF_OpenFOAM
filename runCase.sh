#!/bin/bash

# --- Defaults ---
CASE_ID="default"
MESH_VAL="y"
regions="dsf_cavity gap_O gap_I glass_O1 glass_O2 glass_I1 glass_I2"

usage() {
    echo "Usage: $0 [OPTIONS]"
    echo "  -case [name]   Specify the case name (for log folder)"
    echo "  -mesh [y|n]    Enable/disable meshing (default: n)"
    echo "  -h             Show this help message"
    exit 0
}

# --- Parse Flags ---
while [[ "$#" -gt 0 ]]; do
    case $1 in
        -case) CASE_ID="$2"; shift ;;
        -mesh) MESH_VAL="$2"; shift ;;
        -h|--help) usage ;;
        *) echo "Unknown parameter: $1"; usage ;;
    esac
    shift
done

# --- Setup Log Directory ---
LOG_DIR="logs_$CASE_ID"
mkdir -p "$LOG_DIR"

# Automatically detect processor count from decomposeParDict
N_PROCS=$(awk '/numberOfSubdomains/ {print $2}' system/decomposeParDict | tr -d ';')

# --- Cleanup ---
rm -rf postProcessing
rm -rf processor*

# --- Meshing ---
if [[ "$MESH_VAL" == "y" ]]; then
    echo "[$CASE_ID] Generating mesh..."
    for reg in $regions; do 
        foamCleanPolyMesh -region "$reg" > /dev/null 2>&1
    done
    blockMesh > "$LOG_DIR/log.blockMesh" 2>&1
    splitMeshRegions -cellZones -overwrite > "$LOG_DIR/log.splitMeshRegions" 2>&1
    rm -rf ./constant/polyMesh
fi

# Restore 0 directory
[ -d "0.orig" ] && { rm -rf 0; cp -r 0.orig 0; }

# --- Decomposition & Pre-processing ---
for reg in $regions; do
    ln -sf ../decomposeParDict "system/$reg/decomposeParDict"
done

echo "[$CASE_ID] Decomposing and Pre-processing..."
decomposePar -force -allRegions > "$LOG_DIR/log.decomposePar" 2>&1

for reg in dsf_cavity gap_O gap_I; do
    mpirun -np "$N_PROCS" setExprFields -region "$reg" -parallel > "$LOG_DIR/log.setExprFields.$reg" 2>&1
    mpirun -np "$N_PROCS" changeDictionary -region "$reg" -constant -noZero -parallel > "$LOG_DIR/log.changeDictionary.$reg" 2>&1
    mpirun -np "$N_PROCS" faceAgglomerate -region "$reg" -parallel > "$LOG_DIR/log.faceAgglomerate.$reg" 2>&1
    mpirun -np "$N_PROCS" viewFactorsGen -region "$reg" -parallel > "$LOG_DIR/log.viewFactorsGen.$reg" 2>&1
done

# --- Solver ---
echo "[$CASE_ID] Solving on $N_PROCS procs..."
mpirun -np "$N_PROCS" chtMultiRegionSimpleFoam -parallel > "$LOG_DIR/log.chtMultiRegionSimpleFoam" 2>&1

# --- Move results to the log directory ---
if [ -d "postProcessing" ]; then
    echo "[$CASE_ID] Moving postProcessing data to $LOG_DIR..."
    mv postProcessing "$LOG_DIR/"
    touch "$LOG_DIR/$CASE_ID.foam"
else
    echo "[$CASE_ID] WARNING: No postProcessing folder found!"
fi

echo "[$CASE_ID] Done. Logs: $LOG_DIR"