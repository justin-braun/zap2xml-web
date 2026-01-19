FROM ghcr.io/jef/zap2xml:latest

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
  CMD node -e "const http=require('http'); http.get('http://localhost:8080/xmltv.xml', (res)=>process.exit(res.statusCode===200?0:1)).on('error',()=>process.exit(1));"

ENTRYPOINT ["/entrypoint.sh"]
