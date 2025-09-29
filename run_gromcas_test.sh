#!/bin/bash

# --- Parse arguments ---
if [[ $# -lt 1 ]]; then
    echo "Usage: $0 /path/to/singularity_images"
    exit 1
fi
GROMACS_IMAGE_DIR="$(realpath "$1")"

# --- Setup working directories ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="$(pwd)"   # directory from which the script was called

# --- Build the singularity image ---
mkdir -p "${GROMACS_IMAGE_DIR}"
singularity build "${GROMACS_IMAGE_DIR}/gromacs_2023.2.sif" docker://nvcr.io/hpc/gromacs:2023.2

# --- Download example data into working directory ---
cd "${WORK_DIR}"
wget -q https://zenodo.org/record/3893789/files/GROMACS_heterogeneous_parallelization_benchmark_info_and_systems_JCP.tar.gz 
tar xf GROMACS_heterogeneous_parallelization_benchmark_info_and_systems_JCP.tar.gz 
DATA_DIR="${WORK_DIR}/GROMACS_heterogeneous_parallelization_benchmark_info_and_systems_JCP/stmv"
cd "${DATA_DIR}"

# --- Run GROMACS test ---
export GMX_ENABLE_DIRECT_GPU_COMM=1
SINGULARITY="singularity run --nv -B ${DATA_DIR}:/host_pwd --pwd /host_pwd ${GROMACS_IMAGE_DIR}/gromacs_2023.2.sif"

${SINGULARITY} gmx mdrun \
  -ntmpi 8 -ntomp 16 \
  -nb gpu -pme gpu -npme 1 \
  -update gpu -bonded gpu \
  -nsteps 100000 -resetstep 90000 -noconfout \
  -dlb no -nstlist 300 -pin on -v -gpu_id 01
