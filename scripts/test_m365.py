#!/usr/bin/env python3
"""Máy chủ Microsoft 365 giả lập cho CI (đăng nhập mã thiết bị + gửi thư qua Microsoft Graph):
  python3 scripts/test_m365.py <cổng> <thư mục ghi thư>
App trỏ vào bằng TFA_LOGIN_URL=http://127.0.0.1:<cổng>/ và TFA_GRAPH_URL=http://127.0.0.1:<cổng>/v1.0
- lần hỏi mã đầu tiên trả "authorization_pending" (như người dùng chưa đăng nhập xong), lần sau cấp mã
- /me/sendMail: kiểm tra mã truy cập, giải base64 → ghi thư .eml, trả 202"""
import base64, json, os, sys, urllib.parse
from http.server import BaseHTTPRequestHandler, HTTPServer

port, out = int(sys.argv[1]), sys.argv[2]
os.makedirs(out, exist_ok=True)
state = {'polls': 0, 'n': 0}


class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def send(self, code, obj=None):
        b = json.dumps(obj).encode() if obj is not None else b''
        self.send_response(code)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(b)))
        self.end_headers()
        self.wfile.write(b)

    def body(self):
        return self.rfile.read(int(self.headers.get('Content-Length') or 0))

    def do_GET(self):
        if self.path.startswith('/v1.0/me') and self.headers.get('Authorization') == 'Bearer AT-1':
            return self.send(200, {'mail': 'it@contoso.example', 'userPrincipalName': 'it@contoso.example'})
        self.send(401, {'error': {'code': 'InvalidAuthenticationToken'}})

    def do_POST(self):
        b = self.body()
        if self.path.endswith('/oauth2/v2.0/devicecode'):
            f = urllib.parse.parse_qs(b.decode())
            if 'Mail.Send' not in f.get('scope', [''])[0]:
                return self.send(400, {'error': 'invalid_scope', 'error_description': 'Mail.Send missing'})
            return self.send(200, {'user_code': 'ABCD-1234', 'device_code': 'DEV-1', 'interval': 1,
                                   'verification_uri': 'https://microsoft.com/devicelogin'})
        if self.path.endswith('/oauth2/v2.0/token'):
            f = urllib.parse.parse_qs(b.decode())
            g = f.get('grant_type', [''])[0]
            if g.endswith('device_code'):
                state['polls'] += 1
                if state['polls'] == 1:
                    return self.send(400, {'error': 'authorization_pending'})
                return self.send(200, {'access_token': 'AT-1', 'refresh_token': 'RT-1', 'expires_in': 3600})
            if g == 'refresh_token' and f.get('refresh_token', [''])[0].startswith('RT-'):
                return self.send(200, {'access_token': 'AT-1', 'refresh_token': 'RT-2', 'expires_in': 3600})
            return self.send(400, {'error': 'invalid_grant', 'error_description': 'bad refresh token'})
        if self.path == '/v1.0/me/sendMail':
            if self.headers.get('Authorization') != 'Bearer AT-1':
                return self.send(401, {'error': {'code': 'InvalidAuthenticationToken'}})
            state['n'] += 1
            open(os.path.join(out, 'graph-%d.eml' % state['n']), 'wb').write(base64.b64decode(b))
            return self.send(202)
        self.send(404, {'error': 'not found'})


HTTPServer(('127.0.0.1', port), H).serve_forever()
