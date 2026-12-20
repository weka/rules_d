"""Analysis tests of the ctfe_coverages output group: rules_d declares one -ctfe-coverage file per compile."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")

def _basenames(files):
    return sorted([f.basename for f in files])

def _ctfe_coverage_on_impl(ctx):
    env = analysistest.begin(ctx)
    target = analysistest.target_under_test(env)
    files = target[OutputGroupInfo].ctfe_coverages.to_list()
    asserts.equals(env, ["ctfe_lib.ctfe-coverage", "ctfe_test.ctfe-coverage"], _basenames(files))

    # ldc2 needs -ctfe-coverage=<file>, so the bare toolchain flag is replaced, never passed on.
    # Returning early keeps a failed assert above a failure of this test, not an analysis error.
    own = [f for f in files if f.basename == "ctfe_test.ctfe-coverage"]
    compiles = [a for a in analysistest.target_actions(env) if a.mnemonic == "Dcompile"]
    asserts.equals(env, 1, len(compiles))
    if not own or len(compiles) != 1:
        return analysistest.end(env)
    own = own[0]
    argv = compiles[0].argv
    asserts.true(env, "-ctfe-coverage=" + own.path in argv, "no -ctfe-coverage=%s in %s" % (own.path, argv))
    asserts.false(env, "-ctfe-coverage" in argv, "the bare -ctfe-coverage reached ldc2: %s" % argv)
    asserts.true(env, own in compiles[0].outputs.to_list(), "the compile does not declare %s" % own.path)
    return analysistest.end(env)

ctfe_coverage_on_test = analysistest.make(
    _ctfe_coverage_on_impl,
    config_settings = {str(Label("//:ctfe_coverage")): True},
)

def _ctfe_coverage_off_impl(ctx):
    env = analysistest.begin(ctx)
    target = analysistest.target_under_test(env)
    asserts.equals(env, [], target[OutputGroupInfo].ctfe_coverages.to_list())
    return analysistest.end(env)

ctfe_coverage_off_test = analysistest.make(_ctfe_coverage_off_impl)

# opt passes only the toolchain's common flags, so this checks the bare flag is found there too.
ctfe_coverage_common_opt_test = analysistest.make(
    _ctfe_coverage_on_impl,
    config_settings = {
        str(Label("//:ctfe_coverage_common")): True,
        "//command_line_option:compilation_mode": "opt",
    },
)

def _expect_failure(message):
    def _impl(ctx):
        env = analysistest.begin(ctx)
        asserts.expect_failure(env, message)
        return analysistest.end(env)

    return _impl

# A second -ctfe-coverage=<file> would make ldc2 write one file and bazel wait for the other.
ctfe_coverage_named_file_test = analysistest.make(
    _expect_failure("give -ctfe-coverage without a file"),
    expect_failure = True,
    config_settings = {str(Label("//:ctfe_coverage_named")): True},
)

# Flags in dopts or a d_feature are not seen when the toolchain's flags decide whether to declare the file.
ctfe_coverage_in_dopts_test = analysistest.make(
    _expect_failure("set -ctfe-coverage in the toolchain's compiler flags"),
    expect_failure = True,
)
