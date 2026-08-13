# Extract Data (using wildcards for time directories)
T_11=$(tail -n 1 postProcessing/glass_O1/T_11/*/surfaceFieldValue.dat 2>/dev/null | awk '{print $2}')
T_22=$(tail -n 1 postProcessing/glass_O2/T_22/*/surfaceFieldValue.dat 2>/dev/null | awk '{print $2}')
T_31=$(tail -n 1 postProcessing/glass_I1/T_31/*/surfaceFieldValue.dat 2>/dev/null | awk '{print $2}')
T_42=$(tail -n 1 postProcessing/glass_I2/T_42/*/surfaceFieldValue.dat 2>/dev/null | awk '{print $2}')

echo "${T_11:-NaN},${T_22:-NaN},${T_31:-NaN},${T_42:-NaN}" > output.csv