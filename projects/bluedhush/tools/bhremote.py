#!/usr/bin/env python3
"""BHRemote CLI — EXP289 假 ADB 遥控器客户端。
用法:
  BHREMOTE_URL=http://127.0.0.1:8765 BHREMOTE_TOKEN=... python3 tools/bhremote.py ping
  ... info | tree | screenshot out.png | tap X Y | log 80
口令不写入仓库，由环境变量或 --token 提供。
"""
import argparse, json, os, sys, urllib.parse, urllib.request

BASE = os.environ.get('BHREMOTE_URL', 'http://127.0.0.1:8765').rstrip('/')
TOKEN = os.environ.get('BHREMOTE_TOKEN', '')

def call(path, params=None, method='GET', raw=False):
    qs = ''
    if params:
        qs = '?' + urllib.parse.urlencode(params)
    req = urllib.request.Request(BASE + path + qs, method=method)
    if TOKEN:
        req.add_header('X-BH-Token', TOKEN)
    with urllib.request.urlopen(req, timeout=8) as r:
        data = r.read()
        return data if raw else json.loads(data.decode('utf-8', 'replace'))

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('cmd', choices=['ping','info','tree','screenshot','tap','log','swipe'])
    ap.add_argument('args', nargs='*')
    ap.add_argument('--token', default=None)
    args = ap.parse_args()
    global TOKEN
    if args.token is not None:
        TOKEN = args.token
    try:
        if args.cmd == 'ping': print(json.dumps(call('/ping'), ensure_ascii=False, indent=2))
        elif args.cmd == 'info': print(json.dumps(call('/info'), ensure_ascii=False, indent=2))
        elif args.cmd == 'tree': print(json.dumps(call('/tree'), ensure_ascii=False, indent=2))
        elif args.cmd == 'screenshot':
            out = args.args[0] if args.args else 'remote-screenshot.png'
            open(out, 'wb').write(call('/screenshot', raw=True)); print(out)
        elif args.cmd == 'tap':
            print(json.dumps(call('/tap', {'x': args.args[0], 'y': args.args[1]}, method='POST'), ensure_ascii=False, indent=2))
        elif args.cmd == 'swipe':
            print(json.dumps(call('/swipe', {'x1': args.args[0], 'y1': args.args[1], 'x2': args.args[2], 'y2': args.args[3], 'ms': args.args[4] if len(args.args)>4 else '300'}, method='POST'), ensure_ascii=False, indent=2))
        elif args.cmd == 'log':
            n = args.args[0] if args.args else '80'
            print(call('/log', {'lines': n}, raw=True).decode('utf-8', 'replace'))
    except Exception as e:
        print('BHREMOTE_ERROR: %s' % e, file=sys.stderr); sys.exit(1)

if __name__ == '__main__':
    main()
