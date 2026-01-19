#!/bin/sh
set -eu

SLEEP_TIME="${SLEEP_TIME:-21600}"

PORT="${PORT:-8080}"
OUTPUT_FILE="${OUTPUT_FILE:-/xmltv/xmltv.xml}"
SERVE_DIR="${SERVE_DIR:-$(dirname "$OUTPUT_FILE")}"

mkdir -p "$SERVE_DIR"

start_web() {
  echo "Starting web server on :$PORT, serving $SERVE_DIR"

  # Start a minimal static file server using Node (no extra deps)
  node -e "
    const http=require('http');
    const fs=require('fs');
    const path=require('path');
    const root=process.env.SERVE_DIR || '$SERVE_DIR';
    const port=parseInt(process.env.PORT || '$PORT',10);

    function safePath(p) {
      const decoded = decodeURIComponent(p.split('?')[0]);
      const rel = decoded.replace(/^\/+/, '');
      const full = path.join(root, rel);
      const norm = path.normalize(full);
      if (!norm.startsWith(path.normalize(root + path.sep)) && path.normalize(root) !== norm) {
        return null;
      }
      return norm;
    }

    const server=http.createServer((req,res)=>{
      const p = req.url === '/' ? '/'+path.basename(process.env.OUTPUT_FILE || '$OUTPUT_FILE') : req.url;
      const full = safePath(p);
      if (!full) { res.statusCode=403; return res.end('Forbidden'); }

      fs.stat(full,(err,st)=>{
        if (err || !st.isFile()) { res.statusCode=404; return res.end('Not found'); }
        res.statusCode=200;
        res.setHeader('Content-Type','application/xml; charset=utf-8');
        fs.createReadStream(full).pipe(res);
      });
    });

    server.listen(port,'0.0.0.0',()=>console.log('Web server listening on',port));
  " &
}

run_job() {
  DATE="$(date)"
  echo "Running zap2xml job at: $DATE"
  node dist/index.js || echo "WARNING: zap2xml job exited non-zero"
  echo "Last run time: $DATE"
  echo "Will run in $((SLEEP_TIME / 60)) minutes"
}

start_web
run_job

while true; do
  sleep "$SLEEP_TIME"
  run_job
done
