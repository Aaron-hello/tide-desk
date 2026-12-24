#!/usr/bin/env python3
from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
import secrets,pathlib,hashlib,subprocess,re,webbrowser,sys
page=pathlib.Path(__file__).with_name('index.html')
class Desk(BaseHTTPRequestHandler):
 def log_message(self,*args): pass
 def reply(self,code,kind,body):
  self.send_response(code)
  self.send_header('Content-Type',kind)
  self.send_header('Cache-Control','no-store')
  self.send_header('X-Frame-Options','DENY')
  self.send_header('Content-Length',str(len(body)))
  self.end_headers()
  self.wfile.write(body)
 def do_GET(self):
  if self.headers.get('Host')!=host or self.path!='/':return self.send_error(404)
  self.reply(200,'text/html; charset=utf-8',page.read_bytes().replace(b'__TIDE_LOCAL__',token.encode()))
 def do_POST(self):
  if (self.headers.get('Host')!=host or self.path!='/sync' or self.headers.get('Origin')!=origin or
      self.headers.get('X-Tide')!=token or self.headers.get('Content-Length')!='44'):return self.send_error(403)
  sheet=self.rfile.read(int(self.headers['Content-Length']))
  if hashlib.sha256(sheet).hexdigest()!='580d04fbb7cfdf034ffc7a81679d72f893516aef48746594f8292ac8e75e4f96':return self.send_error(403)
  cfg=subprocess.check_output(['/usr/sbin/scutil','--proxy'],text=True)
  def field(k):return next(iter(re.findall(r'^\s*'+k+r' : (\S+)',cfg,re.M)),'')
  opts=[]
  if field('HTTPSEnable')=='1' and field('HTTPSProxy') and field('HTTPSPort').isdigit():
   opts=['-x','http://'+field('HTTPSProxy')+':'+field('HTTPSPort')]
  url='https://docs.google.com/spreadsheets/d/'+sheet.decode()+'/export?format=xlsx'
  for n in range(3):
   res=subprocess.run(['/usr/bin/curl','-q','-fsL','--proto','=https','--connect-timeout','8','--max-time','22','--max-filesize','16000000','-H','Cache-Control: no-cache',*opts,url],stdout=subprocess.PIPE)
   if not res.returncode and res.stdout.startswith(b'PK'):
    return self.reply(200,'application/octet-stream',res.stdout)
  self.reply(502,'text/plain',b'Google Sheets unavailable')
server=ThreadingHTTPServer(('127.0.0.1',0),Desk)
host='127.0.0.1:'+str(server.server_port)
origin='http://'+host
token=secrets.token_hex(24)
print(origin+'/',flush=True)
if '--headless' not in sys.argv:webbrowser.open(origin+'/')
try:server.serve_forever()
except KeyboardInterrupt:server.server_close()
