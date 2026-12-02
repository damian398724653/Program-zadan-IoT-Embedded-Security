#!/usr/bin/env python3
"""Przykładowe REST API z mTLS. Tożsamość = CN z certyfikatu klienta.
Odwołanie: ładuje CRL (VERIFY_CRL_CHECK_LEAF). SIGHUP = przeładuj certy i CRL bez przerwy w działaniu.
Użycie: rest_api.py --cert srv.crt --key srv.key --ca ca.crt --crl ca.crl --port 8443"""
import argparse, json, signal, ssl, threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

p = argparse.ArgumentParser()
for a in ("cert", "key", "ca", "crl"): p.add_argument("--" + a, required=True)
p.add_argument("--port", type=int, default=8443)
p.add_argument("--host", default="0.0.0.0")
args = p.parse_args()

def make_ctx():
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.minimum_version = ssl.TLSVersion.TLSv1_2
    ctx.load_cert_chain(args.cert, args.key)
    ctx.load_verify_locations(args.ca)
    ctx.load_verify_locations(args.crl)            # CRL trafia do store razem z CA
    ctx.verify_flags |= ssl.VERIFY_CRL_CHECK_LEAF
    ctx.verify_mode = ssl.CERT_REQUIRED
    return ctx

class Holder: ctx = make_ctx()

class H(BaseHTTPRequestHandler):
    def do_GET(self):
        cert = self.connection.getpeercert()
        cn = dict(x[0] for x in cert["subject"]).get("commonName")
        body = json.dumps({"device": cn, "path": self.path, "serial": cert["serialNumber"]}).encode()
        self.send_response(200); self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)
    def log_message(self, *a): pass

class Srv(ThreadingHTTPServer):
    daemon_threads = True
    def get_request(self):
        sock, addr = self.socket.accept()
        # kontekst pobierany przy każdym połączeniu => reload bez restartu
        return Holder.ctx.wrap_socket(sock, server_side=True, do_handshake_on_connect=False), addr
    def handle_error(self, request, client_address): pass

class Handler(H):
    def setup(self):
        try: self.request.do_handshake()
        except (ssl.SSLError, OSError): self.request.close(); raise
        super().setup()

def reload(*_):
    try: Holder.ctx = make_ctx(); print("reloaded", flush=True)
    except Exception as e: print("reload failed:", e, flush=True)
signal.signal(signal.SIGHUP, reload)
print(f"listening :{args.port}", flush=True)
Srv((args.host, args.port), Handler).serve_forever()
