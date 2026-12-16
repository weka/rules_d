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
    own = [f for f in files if f.basename == "ctfe_test.ctfe-coverage"][0]
    compiles = [a for a in analysistest.target_actions(env) if a.mnemonic == "Dcompile"]
    asserts.equals(env, 1, len(compiles))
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
