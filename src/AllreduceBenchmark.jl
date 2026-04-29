module AllreduceBenchmark

using TimerOutputs
using MPI

const MPI_INITIALIZED = Ref(false)
const MPI_RANK = Ref(-1)

function init_mpi()
    if MPI_INITIALIZED[]
        return nothing
    end

    provided = MPI.Init(threadlevel = MPI.THREAD_FUNNELED, finalize_atexit=true)
    @assert provided >= MPI.THREAD_FUNNELED

    MPI_INITIALIZED[] = true
    MPI_RANK[] = MPI.Comm_rank(MPI.COMM_WORLD)

    return nothing
end

@inline mpi_comm() = MPI.COMM_WORLD
@inline mpi_rank() = MPI_RANK[]

# Taken from Trixi.jl
@noinline function max_dt(dt)
    dt = MPI.Allreduce!(Ref(dt), Base.min, mpi_comm())[]
    return dt
end

# Low-level alternative
@noinline function max_dt_lowlevel(dt)
    recv = Ref(dt)
    MPI.API.MPI_Allreduce(MPI.API.MPI_IN_PLACE[], recv, 1, MPI.API.MPI_DOUBLE[], MPI.API.MPI_MIN[], mpi_comm())
    return recv[]
end

function benchmark(samples = 10)
    dt = rand()
    to = TimerOutput()

    rank = mpi_rank()
    # warmup
    @timeit to "warmup $rank" max_dt(dt)
    @timeit to "warmup lowlevel $rank" max_dt_lowlevel(dt)

    for _ in 1:samples
        @timeit to "max_dt $rank" max_dt(dt)
        @timeit to "max_dt_lowlevel $rank" max_dt_lowlevel(dt)
    end

    if rank == 0
        print_timer(to)
    end
end

precompile(benchmark, ())
precompile(benchmark, (Int,))

function main()
    if length(ARGS) > 0
        samples = parse(Int, ARGS[1])
    else
        samples = 10
    end
    init_mpi()
    benchmark(samples)
end

precompile(main, ())
precompile(benchmark, (Int,))
precompile(max_dt, (Float64,))
precompile(max_dt_lowlevel, (Float64,))

end # module AllreduceBenchmark
