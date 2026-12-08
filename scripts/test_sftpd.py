#!/usr/bin/env python3
"""Máy chủ SFTP thử cho CI (kiểm tra nguồn quét SFTP – chỉ đọc danh sách): python3 scripts/test_sftpd.py <thư mục gốc> [cổng] [file vân tay]
Tài khoản: u / "p@ss w". Tạo khoá máy chủ mới mỗi lần chạy; ghi vân tay SHA256 (base64, như curl --hostpubsha256) ra file.
Cần: pip install sftpserver paramiko"""
import base64, hashlib, socket, sys, threading
import paramiko
from sftpserver.stub_sftp import StubSFTPServer

root = sys.argv[1]
port = int(sys.argv[2]) if len(sys.argv) > 2 else 2222
StubSFTPServer.ROOT = root
key = paramiko.RSAKey.generate(2048)
fp = base64.b64encode(hashlib.sha256(key.asbytes()).digest()).decode().rstrip('=')
if len(sys.argv) > 3:
    open(sys.argv[3], 'w').write(fp)


class Srv(paramiko.ServerInterface):
    def check_auth_password(self, user, pw):
        return paramiko.AUTH_SUCCESSFUL if (user, pw) == ('u', 'p@ss w') else paramiko.AUTH_FAILED

    def get_allowed_auths(self, user):
        return 'password'

    def check_channel_request(self, kind, chanid):
        return paramiko.OPEN_SUCCEEDED

    def check_channel_subsystem_request(self, channel, name):
        return super().check_channel_subsystem_request(channel, name)


def serve(conn):
    t = paramiko.Transport(conn)
    t.add_server_key(key)
    t.set_subsystem_handler('sftp', paramiko.SFTPServer, StubSFTPServer)
    t.start_server(server=Srv())
    while t.is_active():
        t.join(1)


s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(('127.0.0.1', port))
s.listen(10)
print('SFTP', port, fp, flush=True)
while True:
    c, _ = s.accept()
    threading.Thread(target=serve, args=(c,), daemon=True).start()
