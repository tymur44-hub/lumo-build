package main

import (
	"fmt"
	"net"
	"net/http"
	"net/http/httputil"
	"net/url"
	"strings"
	"time"
)

// WinUI opens media URIs outside HttpClient. Forward only public storage
// paths, including range requests, through the same authenticated SOCKS port.
func serveMedia(port int, r request) (net.Listener, error) {
	listener, err := net.Listen("tcp4", "127.0.0.1:0")
	if err != nil {
		return nil, err
	}
	proxy := &url.URL{
		Scheme: "socks5", Host: fmt.Sprintf("127.0.0.1:%d", port),
		User: url.UserPassword("lumo", r.Password),
	}
	prefix := "/" + r.MediaKey
	target, _ := url.Parse("https://foniukmpiukuwpcdvdhp.supabase.co")
	handler := &httputil.ReverseProxy{
		Transport: &http.Transport{
			Proxy: http.ProxyURL(proxy), TLSHandshakeTimeout: 12 * time.Second,
			ResponseHeaderTimeout: 30 * time.Second, IdleConnTimeout: time.Minute,
		},
		Rewrite: func(req *httputil.ProxyRequest) {
			req.SetURL(target)
			req.Out.Header = make(http.Header)
			for _, name := range []string{"Range", "If-Range", "If-None-Match"} {
				if value := req.In.Header.Get(name); value != "" {
					req.Out.Header.Set(name, value)
				}
			}
		},
	}
	media := http.StripPrefix(prefix, handler)
	server := &http.Server{
		ReadHeaderTimeout: 5 * time.Second, IdleTimeout: time.Minute,
		Handler: http.HandlerFunc(func(w http.ResponseWriter, req *http.Request) {
			if (req.Method != "GET" && req.Method != "HEAD") ||
				!strings.HasPrefix(req.URL.Path, prefix+"/storage/v1/object/public/") ||
				strings.Contains(req.URL.Path, "..") || req.ContentLength != 0 {
				http.NotFound(w, req)
				return
			}
			media.ServeHTTP(w, req)
		}),
	}
	go server.Serve(listener)
	return listener, nil
}
