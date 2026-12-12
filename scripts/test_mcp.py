#!/usr/bin/env python3
"""Kiểm thử máy chủ MCP của tFolderAudit (stdio hoặc HTTP) – dùng ở CI và khi phát triển.

  python3 scripts/test_mcp.py stdio <tfacli> <thư mục mẫu> [--write]
  python3 scripts/test_mcp.py http  <url /mcp> <token> <thư mục mẫu>

Thư mục mẫu cần có: ảnh PNG đổi đuôi .dat (anh-doi.dat), 2 file giống hệt (A/bao cao.xlsx, B/bao cao - Copy.xlsx),
thư mục con "Kế toán". Gửi JSON với ensure_ascii=True (\\uXXXX) như nhiều client thật.
"""
import json, subprocess, sys, urllib.request

def fail(msg):
    print('LỖI:', msg)
    sys.exit(1)

class Stdio:
    def __init__(self, exe, extra):
        self.p = subprocess.Popen([exe, '--mcp'] + extra, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        self.n = 0
        self.notes = []
    def call(self, method, params=None):
        self.n += 1
        msg = {'jsonrpc': '2.0', 'id': self.n, 'method': method}
        if params is not None:
            msg['params'] = params
        self.p.stdin.write((json.dumps(msg) + '\n').encode())
        self.p.stdin.flush()
        while True:
            line = self.p.stdout.readline()
            if not line:
                fail('máy chủ đóng stdout')
            r = json.loads(line)
            if r.get('method', '').startswith('notifications/'):
                self.notes.append(r)
                continue
            if r.get('id') != self.n:
                fail('sai id: %r' % r)
            return r
    def notify(self, method):
        self.p.stdin.write((json.dumps({'jsonrpc': '2.0', 'method': method}) + '\n').encode())
        self.p.stdin.flush()
    def close(self):
        self.p.stdin.close()
        self.p.wait(10)

class Http:
    def __init__(self, url, token):
        self.url, self.token, self.n = url, token, 0
    def raw(self, body, token=None):
        req = urllib.request.Request(self.url, data=body.encode(), method='POST',
            headers={'Content-Type': 'application/json', 'Accept': 'application/json, text/event-stream',
                     'Authorization': 'Bearer ' + (self.token if token is None else token)})
        try:
            with urllib.request.urlopen(req, timeout=120) as f:
                return f.status, f.read().decode()
        except urllib.error.HTTPError as e:
            return e.code, e.read().decode()
    def call(self, method, params=None):
        self.n += 1
        msg = {'jsonrpc': '2.0', 'id': self.n, 'method': method}
        if params is not None:
            msg['params'] = params
        st, body = self.raw(json.dumps(msg))
        if st != 200:
            fail('HTTP %d: %s' % (st, body))
        return json.loads(body)
    def notify(self, method):
        st, _ = self.raw(json.dumps({'jsonrpc': '2.0', 'method': method}))
        if st not in (200, 202, 204):
            fail('thông báo trả HTTP %d' % st)
    def close(self):
        pass

def tool(c, name, args, want_error=False):
    r = c.call('tools/call', {'name': name, 'arguments': args, '_meta': {'progressToken': 'p1'}})
    if 'error' in r:
        fail('%s: %r' % (name, r['error']))
    res = r['result']
    if res.get('isError') != want_error:
        fail('%s: isError=%r – %s' % (name, res.get('isError'), res['content'][0]['text'][:400]))
    if want_error:
        return res['content'][0]['text']
    sc = res['structuredContent']
    if json.loads(res['content'][0]['text']) != sc:
        fail(name + ': content text khác structuredContent')
    return sc

def main():
    mode = sys.argv[1]
    if mode == 'stdio':
        exe, root = sys.argv[2], sys.argv[3]
        write = '--write' in sys.argv
        c = Stdio(exe, ['--mcp-allow-write'] if write else [])
    else:
        c = Http(sys.argv[2], sys.argv[3])
        root = sys.argv[4]
        write = False
        st, _ = c.raw('{"jsonrpc":"2.0","id":1,"method":"ping"}', token='sai')
        if st != 401:
            fail('token sai phải bị từ chối (401), được %d' % st)
    r = c.call('initialize', {'protocolVersion': '2025-06-18', 'capabilities': {}, 'clientInfo': {'name': 'test', 'version': '1'}})
    if r['result']['serverInfo']['name'] != 'tfolderaudit' or r['result']['protocolVersion'] != '2025-06-18':
        fail('initialize: %r' % r)
    c.notify('notifications/initialized')
    if c.call('ping').get('result') != {}:
        fail('ping')
    names = [t['name'] for t in c.call('tools/list')['result']['tools']]
    for n in ['scan', 'top_folders', 'largest_files', 'find_files', 'files_by_type', 'duplicates', 'permissions',
              'permission_risks', 'security_scan', 'compare_previous', 'growth_trend', 'export_report']:
        if n not in names:
            fail('thiếu công cụ ' + n)
    if write != ('fix_extensions' in names):
        fail('công cụ ghi chỉ có khi --mcp-allow-write')
    s = tool(c, 'scan', {'path': root})
    if s['files'] < 4 or not s['largest_top_folders']:
        fail('scan: %r' % s)
    t = tool(c, 'top_folders', {'path': root, 'depth': 2})
    if not any(f['folder'] == 'Kế toán' for f in t['folders']):
        fail('top_folders thiếu "Kế toán" (UTF-8): %r' % [f['folder'] for f in t['folders']])
    f = tool(c, 'find_files', {'path': root, 'query': 'ext=xlsx', 'limit': 1})
    if f['matches'] != 2 or len(f['files']) != 1 or f.get('next_offset') != 1:
        fail('find_files: %r' % f)
    if 'query not understood' not in tool(c, 'find_files', {'path': root, 'query': 'kich-thuoc>1'}, want_error=True):
        fail('find_files sai cú pháp phải báo lỗi')
    b = tool(c, 'files_by_type', {'path': root, 'real_type': True})
    if b['wrong_extension'] < 1 or not any(i['file'] == 'anh-doi.dat' and i.get('fixed_name') == 'anh-doi.png' for i in b['issues']):
        fail('files_by_type real: %r' % b)
    d = tool(c, 'duplicates', {'path': root, 'mode': 'content', 'min_size': '1KB'})
    if d['groups_found'] != 1 or len(d['groups'][0]['files']) != 2:
        fail('duplicates: %r' % d)
    p = tool(c, 'permissions', {'path': root, 'depth': 2, 'active_directory': False})
    if p['folders_checked'] < 1 or not p['accounts']:
        fail('permissions: %r' % p)
    tool(c, 'permission_risks', {'path': root})
    tool(c, 'security_scan', {'path': root})
    tool(c, 'compare_previous', {'path': root})
    tool(c, 'growth_trend', {'path': root})
    e = tool(c, 'export_report', {'path': root, 'format': 'csv'})
    if not e['written']:
        fail('export_report: %r' % e)
    if 'unknown tool' not in json.dumps(c.call('tools/call', {'name': 'xoa_het', 'arguments': {}})):
        fail('công cụ lạ phải báo lỗi')
    pr = c.call('prompts/list')['result']['prompts']
    if 'storage_audit' not in [x['name'] for x in pr]:
        fail('prompts/list')
    g = c.call('prompts/get', {'name': 'permission_review', 'arguments': {'path': root}})['result']
    if root not in g['messages'][0]['content']['text']:
        fail('prompts/get')
    rs = c.call('resources/list')['result']['resources']
    if 'tfa://session' not in [x['uri'] for x in rs]:
        fail('resources/list')
    rd = c.call('resources/read', {'uri': 'tfa://session'})['result']['contents'][0]['text']
    if root not in rd:
        fail('resources/read tfa://session: ' + rd)
    if c.call('nope/method').get('error', {}).get('code') != -32601:
        fail('phương thức lạ phải -32601')
    if write:
        plan = tool(c, 'fix_extensions', {'path': root})
        if plan.get('files', 0) < 1 or not plan.get('confirm_code'):
            fail('fix_extensions bước 1: %r' % plan)
        if 'confirmation code is invalid' not in tool(c, 'fix_extensions', {'path': root, 'confirm': 'ZZZZZZ'}, want_error=True):
            fail('mã xác nhận sai phải bị từ chối')
        plan = tool(c, 'fix_extensions', {'path': root})
        done = tool(c, 'fix_extensions', {'path': root, 'confirm': plan['confirm_code']})
        if done['renamed'] < 1:
            fail('fix_extensions bước 2: %r' % done)
        u1 = tool(c, 'undo_fix_extensions', {'log_file': done['log_file']})
        u2 = tool(c, 'undo_fix_extensions', {'log_file': done['log_file'], 'confirm': u1['confirm_code']})
        if u2['restored'] != done['renamed']:
            fail('undo_fix_extensions: %r' % u2)
        # hoàn tác sửa đuôi làm mới lần quét → tìm trùng lại rồi cách ly bản thừa (2 bước) và hoàn tác
        tool(c, 'duplicates', {'path': root, 'mode': 'content', 'min_size': '1KB'})
        q = tool(c, 'quarantine_duplicates', {'path': root})
        if q['files'] != 1 or not q.get('confirm_code'):
            fail('quarantine_duplicates bước 1: %r' % q)
        q2 = tool(c, 'quarantine_duplicates', {'path': root, 'confirm': q['confirm_code']})
        if q2['moved'] != 1 or not q2.get('log_file'):
            fail('quarantine_duplicates bước 2: %r' % q2)
        u = tool(c, 'undo_quarantine', {'log_file': q2['log_file']})
        u = tool(c, 'undo_quarantine', {'log_file': q2['log_file'], 'confirm': u['confirm_code']})
        if u['restored'] != 1:
            fail('undo_quarantine: %r' % u)
    c.close()
    if mode == 'stdio':
        # --mcp-roots: ngoài thư mục được phép phải bị từ chối
        r2 = Stdio(exe, ['--mcp-roots', root])
        r2.call('initialize', {'protocolVersion': '2025-06-18', 'capabilities': {}, 'clientInfo': {'name': 't', 'version': '1'}})
        if 'outside the allowed roots' not in tool(r2, 'scan', {'path': root + '/..'}, want_error=True):
            fail('--mcp-roots không chặn')
        tool(r2, 'top_folders', {'path': root + '/Kế toán'})
        r2.close()
    print('MCP OK (%s): %d công cụ' % (mode, len(names)))

if __name__ == '__main__':
    main()
