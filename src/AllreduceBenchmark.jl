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

@noinline function max_dt(dt)
    dt = MPI.Allreduce!(Ref(dt), Base.min, mpi_comm())[]
    return dt
end

function benchmark(samples = 10)
    dt = rand()
    to = TimerOutput()

    rank = mpi_rank()
    # warmup
    @timeit to "warmup $rank" max_dt(dt)

    for _ in 1:samples
        @timeit to "max_dt $rank" max_dt(dt)
    end
    if rank == 0
        print_timer(to)
    end
end

precompile(benchmark, ())
precompile(benchmark, (Int,))

function (@main)(ARGS)
    if length(ARGS) > 0
        samples = parse(Int, ARGS[1])
    else
        samples = 10
    end
    init_mpi()
    benchmark(samples)
end

end # module AllreduceBenchmark
