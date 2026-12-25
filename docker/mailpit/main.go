// Runs Mailpit behind a proxy that adds the menu to its pages
package main

import (
	"bytes"
	"io"
	"log"
	"net/http"
	"net/http/httputil"
	"net/url"
	"os"
	"os/exec"
	"os/signal"
	"regexp"
	"strconv"
	"strings"
	"syscall"
)

const mailpitAddress = "127.0.0.1:8025"

// Mailpit only allows scripts with the nonce of the page
var pageScript = regexp.MustCompile(`<script src="[^"]*/dist/app\.js[^"]*" (nonce="[^"]*")>`)

func main() {
	if len(os.Args) > 1 {
		log.Fatal(syscall.Exec("/mailpit", os.Args, os.Environ()))
	}
	go func() { log.Fatal(http.ListenAndServe(os.Getenv("MP_UI_BIND_ADDR"), pages())) }()
	os.Exit(runMailpit())
}

func runMailpit() int {
	mailpit := exec.Command("/mailpit")
	mailpit.Env = append(os.Environ(), "MP_UI_BIND_ADDR="+mailpitAddress)
	mailpit.Stdout, mailpit.Stderr = os.Stdout, os.Stderr
	signals := make(chan os.Signal, 1)
	signal.Notify(signals, syscall.SIGTERM, syscall.SIGINT)
	if err := mailpit.Start(); err != nil {
		log.Fatal(err)
	}
	go func() {
		for received := range signals {
			_ = mailpit.Process.Signal(received)
		}
	}()
	_ = mailpit.Wait()
	return mailpit.ProcessState.ExitCode()
}

func pages() http.Handler {
	mux := http.NewServeMux()
	for path, file := range map[string]string{"/wsj-menu.js": "/menu/menu.js", "/wsj-components.json": "/components.json"} {
		mux.HandleFunc(path, func(w http.ResponseWriter, r *http.Request) { http.ServeFile(w, r, file) })
	}
	mux.Handle("/", mailpitProxy())
	return mux
}

func mailpitProxy() http.Handler {
	proxy := httputil.NewSingleHostReverseProxy(&url.URL{Scheme: "http", Host: mailpitAddress})
	direct := proxy.Director
	proxy.Director = func(request *http.Request) {
		direct(request)
		if strings.Contains(request.Header.Get("Accept"), "text/html") {
			request.Header.Del("Accept-Encoding")
		}
	}
	proxy.ModifyResponse = addMenu
	return proxy
}

func addMenu(response *http.Response) error {
	if !strings.HasPrefix(response.Header.Get("Content-Type"), "text/html") {
		return nil
	}
	page, err := io.ReadAll(response.Body)
	if err != nil {
		return err
	}
	_ = response.Body.Close()
	page = pageScript.ReplaceAll(page, []byte(`<script src="/wsj-menu.js" $1 defer></script>$0`))
	response.Body = io.NopCloser(bytes.NewReader(page))
	response.ContentLength = int64(len(page))
	response.Header.Set("Content-Length", strconv.Itoa(len(page)))
	return nil
}
