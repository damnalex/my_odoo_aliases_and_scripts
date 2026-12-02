#!/usr/bin/env python3
import glob
import os
import subprocess
import sys


def std_in_to_lines():
    return [line.strip() for line in sys.stdin.readlines() if line.strip()]


def has_neutralisation_file(module_path):
    neutralisation_file = os.path.join(module_path, "data/neutralize.sql")
    return os.path.isfile(neutralisation_file)


def looks_like_it_needs_neutralisation(module_path):
    # likely needs neutralisation if:
    # uses the requests library
    # referes to api keys in the code
    # refers to passwords
    # refers to secrets
    # refers to production or test or demo environments
    # this will just do a grep search recursively in the module path for these keywords
    keywords = ["requests", "api_key", "password", "secret", "production"]
    matched = []
    for keyword in keywords:
        try:
            result = subprocess.run(
                ["grep", "-r", keyword, module_path], stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False
            )
            if result.returncode == 0:
                matched.append(keyword)
        except Exception as e:
            print(f"Error while searching for keyword '{keyword}' in {module_path}: {e}")
    return matched


def quick_assessment(module_path):
    if "test" in module_path or "industry" in module_path:
        return "OK 🟢", None
    if has_neutralisation_file(module_path):
        return "Already done ❤️", None
    if matches := looks_like_it_needs_neutralisation(module_path):
        return "⚠️ DANGER !!!", matches
    return "normal check", None


def gen_module_with_version(input_lines, force_version=None):
    for line in input_lines:
        if force_version:
            yield line.strip(), force_version
            continue
        name_section, versions_section = line.split("(")
        versions = versions_section.strip(")").split(",")
        name = name_section.strip()
        for version in versions:
            yield name, version.strip().replace("~", "-")


def _module_path_from_gen(itt):
    for name, version in itt:
        possible_paths = [
            f"$SRC_MULTI/{version}/odoo/addons/{name}",
            f"$SRC_MULTI/{version}/enterprise/{name}",
            f"$SRC_MULTI/{version}/industry/{name}",
        ]
        # print(possible_paths)
        # get exact manifest with find command
        find_commands = [f"find {path} -name '__manifest__.py' " for path in possible_paths]
        # print(find_commands)
        for find_command in find_commands:
            subprocess_result = subprocess.run(
                find_command, shell=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False
            )
            output = subprocess_result.stdout.decode("utf-8").strip()
            if output:
                # print(output)
                yield output.removesuffix("/__manifest__.py")


if __name__ == "__main__":
    import argparse

    argparser = argparse.ArgumentParser(description="Check if modules need neutralisation")
    # --version X.Y
    argparser.add_argument("--version", type=str, help="Specify the version to check")
    # --danger
    argparser.add_argument("--danger", action="store_true", help="Show only modules that trigger the danger assessment")
    args = argparser.parse_args()

    input_lines = std_in_to_lines()
    paths = _module_path_from_gen(gen_module_with_version(input_lines, args.version))
    # print(paths)
    for path in paths:
        assessment, val = quick_assessment(path)
        if val:
            print(f"{path}: {assessment}, {val}")
        elif not args.danger:
            print(f"{path}: {assessment}")
