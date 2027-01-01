"""Repeatable subprocess MCP acceptance. Real reads only; never sends confirmed=true."""
import argparse
import json
from pathlib import Path
import subprocess

parser = argparse.ArgumentParser()
parser.add_argument("executable")
args = parser.parse_args()
exe = str(Path(args.executable).resolve())

def request(identifier, method, params=None):
    return {"jsonrpc": "2.0", "id": identifier, "method": method, "params": params or {}}

initialize = request(1, "initialize", {
    "protocolVersion": "2025-11-25",
    "clientInfo": {"name": "cpu-memory-mcp-acceptance", "version": "1"},
    "capabilities": {},
})
ready = {"jsonrpc": "2.0", "method": "notifications/initialized"}
messages = [
    request(0, "tools/list"),
    initialize, ready,
    request(2, "tools/list"),
    request(3, "tools/call", {"name": "memory_status", "arguments": {}}),
    request(4, "tools/call", {"name": "memory_status", "arguments": {"extra": 1}}),
    request(5, "tools/call", {"name": "memory_cleanup", "arguments": {}}),
    request(6, "unknown"),
    request(7, "ping"),
    request(8, "tools/call", {"name": "memory_status", "arguments": {}}),
]

def run(messages, maintenance=False):
    command = [exe, "--mcp"] + (["--allow-maintenance"] if maintenance else [])
    result = subprocess.run(command, input="\n".join(json.dumps(m) for m in messages) + "\n",
                            capture_output=True, text=True, encoding="utf-8", timeout=30)
    assert result.returncode == 0, result.stderr
    return {r["id"]: r for r in map(json.loads, result.stdout.splitlines())}

data = run(messages)
assert data[0]["error"]["code"] == -32000
assert data[1]["result"]["protocolVersion"] == "2025-11-25"
assert len(data[2]["result"]["tools"]) == 3
for identifier in (3, 8):
    result = data[identifier]["result"]
    report = result["structuredContent"]
    assert not result["isError"] and report["completion"] == "success"
    assert report["samples"][0]["metrics"]["physical"]["total_bytes"] > 0
    assert report["action"] is None and report["output_dir"] is None
for identifier in (4, 5):
    assert data[identifier]["error"]["code"] == -32602
assert data[6]["error"]["code"] == -32601
assert data[7]["result"] == {}
opt_in = run([initialize, ready, request(2, "tools/list"),
              request(3, "tools/call", {"name": "memory_cleanup", "arguments": {"confirmed": False}}),
              request(4, "tools/call", {"name": "memory_process_cleanup", "arguments": {"confirmed": False}})], True)
assert len(opt_in[2]["result"]["tools"]) == 6
assert opt_in[3]["error"]["code"] == -32602
assert opt_in[4]["error"]["code"] == -32602
print(json.dumps({"passed": True, "real_reads": 2, "maintenance_dispatched": False,
                  "readonly_tools": 3, "opt_in_tools": 6,
                  "actual_memory": data[8]["result"]["structuredContent"]["samples"][0]["metrics"]["physical"]}))
