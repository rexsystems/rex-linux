#!/usr/bin/env python3
"""Tiny QMP client for CI: screendump and quit.

usage: qmp.py SOCKET screendump FILE.ppm
       qmp.py SOCKET quit
"""
import json
import socket
import sys


def main():
    sock_path, cmd = sys.argv[1], sys.argv[2]
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(30)
    s.connect(sock_path)
    f = s.makefile("rw")
    json.loads(f.readline())  # greeting

    def call(execute, **arguments):
        msg = {"execute": execute}
        if arguments:
            msg["arguments"] = arguments
        f.write(json.dumps(msg) + "\n")
        f.flush()
        while True:
            reply = json.loads(f.readline())
            if "return" in reply or "error" in reply:
                return reply

    call("qmp_capabilities")
    if cmd == "screendump":
        print(call("screendump", filename=sys.argv[3]))
    elif cmd == "quit":
        print(call("quit"))
    else:
        raise SystemExit(f"unknown command {cmd}")


if __name__ == "__main__":
    main()
