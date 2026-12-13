"""Send Python code to a running Blender window (MCP bridge) on any port.

Usage:
    python Tools/Blender/bl.py <port> <script.py> [arg ...]   run a file (sys.argv inside = [script, args...])
    python Tools/Blender/bl.py <port> -c "code"                run a snippet

The code runs inside Blender. Assign a dict to `result` to get it printed back as JSON.
Exit code 1 if Blender reported an error.
"""
import json
import socket
import sys


def send(port, code, timeout=1800):
    req = json.dumps({"type": "execute", "code": code, "strict_json": False}) + "\0"
    with socket.create_connection(("localhost", port), timeout=timeout) as s:
        s.sendall(req.encode("utf-8"))
        buf = bytearray()
        while b"\0" not in buf:
            chunk = s.recv(1 << 16)
            if not chunk:
                break
            buf.extend(chunk)
    return json.loads(bytes(buf).split(b"\0", 1)[0].decode("utf-8"))


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(2)
    port = int(sys.argv[1])
    if sys.argv[2] == "-c":
        code = sys.argv[3]
    else:
        import os
        path = os.path.abspath(sys.argv[2]).replace("\\", "/")
        args = sys.argv[3:]
        with open(path, "r", encoding="utf-8-sig") as f:
            body = f.read()
        # Run the file as if it were __main__, with its own folder importable and argv set.
        code = (
            "import sys, os\n"
            f"__file__ = {path!r}\n"
            f"sys.argv = [{path!r}] + {args!r}\n"
            "_d = os.path.dirname(os.path.abspath(__file__))\n"
            "_d in sys.path or sys.path.insert(0, _d)\n"
            "__name__ = '__main__'\n"
        ) + body
    resp = send(port, code)
    if resp.get("stdout"):
        print(resp["stdout"], end="")
    if resp.get("stderr"):
        print(resp["stderr"], end="", file=sys.stderr)
    if resp.get("status") != "ok":
        print(resp.get("message", resp), file=sys.stderr)
        sys.exit(1)
    if resp.get("result"):
        print(json.dumps(resp["result"], indent=1))


if __name__ == "__main__":
    main()
