# Professional PNG settings
set terminal pngcairo size 1024,768 font "Arial,12"
if (!exists("DIR")) DIR='.'
if (!exists("DATA_DIR")) DATA_DIR='.'

set grid
set key outside right center
set xlabel "Iterations"

# --- 1. TEMPERATURES ---
set output DIR.'/Temperatures.png'
set title "DSF Surface Temperatures [K]"
set ylabel "Temperature [K]"
plot DATA_DIR."/glass_O1/T_11/0/surfaceFieldValue.dat" u 1:2 w lines lw 2 title 'T_{11}', \
     DATA_DIR."/glass_O2/T_22/0/surfaceFieldValue.dat" u 1:2 w lines lw 2 title 'T_{22}', \
     DATA_DIR."/glass_I1/T_31/0/surfaceFieldValue.dat" u 1:2 w lines lw 2 title 'T_{31}', \
     DATA_DIR."/glass_I2/T_42/0/surfaceFieldValue.dat" u 1:2 w lines lw 2 title 'T_{42}'

# --- 2. MASS FLUX ---
set output DIR.'/MassFlux.png'
set title "Cavity Mass Flow Rate [kg/s]"
set ylabel "Mass Flux [kg/s]"
plot DATA_DIR."/dsf_cavity/massFluxMonitor/0/surfaceFieldValue.dat" u 1:2 w lines lw 2 lc rgb "black" title 'Mass Flux'

# --- 3. HEAT FLUX ---
set output DIR.'/HeatFlux.png'
set title "Surface Heat Flux [W/m^2] or [W]"
set ylabel "Heat Flux"
plot DATA_DIR."/glass_O1/q_11/0/wallHeatFlux.dat" u 1:5 w lines lw 2 title 'q_{11}', \
     DATA_DIR."/glass_O2/q_22/0/wallHeatFlux.dat" u 1:5 w lines lw 2 title 'q_{22}', \
     DATA_DIR."/glass_I1/q_31/0/wallHeatFlux.dat" u 1:5 w lines lw 2 title 'q_{31}', \
     DATA_DIR."/glass_I2/q_42/0/wallHeatFlux.dat" u 1:5 w lines lw 2 title 'q_{42}'