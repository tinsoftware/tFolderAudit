#!/usr/bin/env python3
"""Máy chủ FTP thử cho CI (kiểm tra nguồn quét từ xa – chỉ đọc): python3 scripts/test_ftpd.py <thư mục gốc> [cổng]
Tài khoản: u / "p@ss w" (chỉ đọc) và ẩn danh. Cần: pip install pyftpdlib"""
import sys
from pyftpdlib.authorizers import DummyAuthorizer
from pyftpdlib.handlers import FTPHandler
from pyftpdlib.servers import FTPServer

root = sys.argv[1]
port = int(sys.argv[2]) if len(sys.argv) > 2 else 2121
a = DummyAuthorizer()
a.add_user('u', 'p@ss w', root, perm='elr')
a.add_anonymous(root)
h = FTPHandler
h.authorizer = a
h.passive_ports = range(60000, 60100)
h.encoding = 'utf-8'
FTPServer(('127.0.0.1', port), h).serve_forever()
