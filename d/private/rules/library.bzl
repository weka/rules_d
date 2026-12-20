"""Rule for compiling D libraries."""

load("//d/private:providers.bzl", "DInfo")
load("//d/private/rules:compile.bzl", "TARGET_TYPE", "compilation_action", "library_attrs")

def _d_library_impl(ctx):
    """Implementation of d_library rule."""
    d_info = compilation_action(ctx, target_type = TARGET_TYPE.LIBRARY)

    # Handle header-only or deps-only libraries (no compilation_output)
    files = depset([d_info.compilation_output]) if d_info.compilation_output else depset()
    return [
        d_info,
        DefaultInfo(files = files),
        OutputGroupInfo(time_traces = d_info.time_traces, ctfe_coverages = d_info.ctfe_coverages),
    ]

d_library = rule(
    implementation = _d_library_impl,
    attrs = library_attrs,
    toolchains = ["//d:toolchain_type"],
    provides = [DInfo],
)
