include(normpath(joinpath(@__DIR__, "..", "..", "support", "WidebandLineParameterExample.jl")))

function main()
    output_dir = artifact_directory(ARGS, joinpath(@__DIR__, "outputs"))
    segment, uncertainty_segment = overhead_fit_segments()
    artifacts = write_coupled_line_fit_artifacts(
        output_dir,
        segment;
        uncertainty_segments=[uncertainty_segment],
    )
    println(
        "Overhead coupled fit: order=",
        last(artifacts.result.attempts).order,
        " error=",
        artifacts.result.maximum_relative_fit_error,
        " continuous_passivity=",
        artifacts.result.certificate_after_enforcement.continuous_passivity_passed,
    )
end

main()
