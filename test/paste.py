"""Sends a text to the clipboard of the VNC server on a local port, clicks in the middle
of the screen and presses Ctrl+V."""
import socket
import struct
import sys
import time

CTRL, V = 0xFFE3, 0x76
s = socket.create_connection(("127.0.0.1", int(sys.argv[2])), 5)


def read(n):
    data = b""
    while len(data) < n:
        chunk = s.recv(n - len(data))
        if not chunk:
            sys.exit("the VNC server closed the connection")
        data += chunk
    return data


def key(code, down):
    s.sendall(struct.pack(">BBHI", 4, down, 0, code))
    time.sleep(0.1)


def pointer(buttons, x, y):
    s.sendall(struct.pack(">BBHH", 5, buttons, x, y))
    time.sleep(0.1)


read(12)
s.sendall(b"RFB 003.008\n")
read(read(1)[0])
s.sendall(b"\x01")  # No password.
if read(4) != bytes(4):
    sys.exit("the VNC server refused the connection")
s.sendall(b"\x01")  # Shared.
width, height = struct.unpack(">HH", read(4))
print(f"{width}x{height}")
read(16)
read(struct.unpack(">I", read(4))[0])

x, y = width // 2, height // 2
for buttons in (0, 1, 0):
    pointer(buttons, x, y)
text = sys.argv[1].encode("latin-1")
s.sendall(struct.pack(">BBHI", 6, 0, 0, len(text)) + text)
time.sleep(1.5)
key(CTRL, 1)
key(V, 1)
key(V, 0)
key(CTRL, 0)
time.sleep(0.6)
