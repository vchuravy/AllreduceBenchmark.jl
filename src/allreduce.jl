using TimerOutputs
using MPI

const MPI_INITIALIZED = Ref(false)

function init_mpi()
    if MPI_INITIALIZED[]
        return nothing
    end

    provided = MPI.Init(threadlevel = MPI.THREAD_FUNNELED, finalize_atexit=true)
    @assert provided >= MPI.THREAD_FUNNELED

    MPI_INITIALIZED[] = true

    return nothing
end

@inline mpi_comm() = MPI.COMM_WORLD

@noinline function max_dt(dt)
    dt = MPI.Allreduce!(Ref(dt), Base.min, mpi_comm())[]
    return dt
end

function benchmark(samples = 10)
    dt = rand()
    to = TimerOutput()

    # warmup
    @timeit to "warmup" max_dt(dt)

    for _ in 1:samples
        @timeit to "max_dt" max_dt(dt)
    end
    print_timer(to)
end

@time init_mpi()
benchmark()
