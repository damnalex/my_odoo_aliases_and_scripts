import os
import pty
import select
import subprocess
import sys

helper = sys.argv[1]
url = "https://github.com/login/device"
master, slave = pty.openpty()
process = subprocess.Popen([helper, url], stdout=slave, stderr=slave, close_fds=True)
os.close(slave)
try:
    assert select.select([master], [], [], 5)[0], "browser helper did not notify the terminal"
    message = os.read(master, 8192).decode()
    assert process.wait(timeout=5) == 0
    assert f"Open this URL in your host browser: {url}" in message
finally:
    os.close(master)

master, slave = pty.openpty()
parent = subprocess.Popen(
    [
        sys.executable,
        "-c",
        "import subprocess, sys; sys.exit(subprocess.run(sys.argv[1:], stderr=subprocess.PIPE).returncode)",
        helper,
        url,
    ],
    stdin=subprocess.DEVNULL,
    stdout=slave,
    stderr=subprocess.PIPE,
    close_fds=True,
    start_new_session=True,
)
os.close(slave)
try:
    assert select.select([master], [], [], 5)[0], "browser helper could not reach its parent's terminal"
    message = os.read(master, 8192).decode()
    assert parent.wait(timeout=5) == 0
    assert f"Open this URL in your host browser: {url}" in message
finally:
    os.close(master)

for invalid_url in ("file:///etc/passwd", "https://example.com/\x1b[2J"):
    result = subprocess.run([helper, invalid_url], capture_output=True, text=True)
    assert result.returncode != 0, f"invalid URL accepted: {invalid_url!r}"

result = subprocess.run(
    [helper, url], stdin=subprocess.DEVNULL, capture_output=True, text=True, start_new_session=True
)
assert result.returncode != 0 and url in result.stderr, "missing terminal was not reported"
print("Browser helper OK")
