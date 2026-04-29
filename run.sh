#!/bin/bash
#SBATCH --job-name=allreduce-benchmark
#SBATCH --output=logs/%x_%j.out
#SBATCH --error=logs/%x_%j.err
#SBATCH --cpus-per-task=4
#SBATCH --time=00:05:00

mkdir -p logs

julia --project=. -e "import Pkg; Pkg.resolve(); Pkg.instantiate()"

srun julia --project=. -e "import AllreduceBenchmark; AllreduceBenchmark.main()"