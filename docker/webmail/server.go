package main

import (
	"encoding/base64"
	"encoding/json"
	"errors"
	"net/http"
	"strings"
)

const mailboxesRequest = `[["user",{"userMask":["*"]},""]]`

// withMenu also serves the files of the menu. The list of the mailboxes comes from Dovecot
func withMenu(pages http.Handler) http.Handler {
	files := http.StripPrefix("/webmail/", http.FileServer(http.Dir("/webmail")))
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch {
		case r.URL.Path == "/webmail/mailboxes.php":
			writeMailboxes(w)
		case r.URL.Path == "/wsj-menu.js":
			http.ServeFile(w, r, "/menu/menu.js")
		case r.URL.Path == "/wsj-components.json":
			http.ServeFile(w, r, "/components.json")
		case strings.HasPrefix(r.URL.Path, "/webmail/"):
			files.ServeHTTP(w, r)
		default:
			pages.ServeHTTP(w, r)
		}
	})
}

func writeMailboxes(w http.ResponseWriter) {
	mailboxes, err := readMailboxes()
	if err != nil {
		http.Error(w, err.Error(), http.StatusBadGateway)
		return
	}
	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(mailboxes)
}

func readMailboxes() ([]string, error) {
	request, err := http.NewRequest(http.MethodPost, "http://dovecot:8080/doveadm/v1", strings.NewReader(mailboxesRequest))
	if err != nil {
		return nil, err
	}
	request.Header.Set("Content-Type", "application/json")
	request.Header.Set("Authorization", "X-Dovecot-API "+base64.StdEncoding.EncodeToString([]byte("wsj-development")))
	answer, err := http.DefaultClient.Do(request)
	if err != nil {
		return nil, err
	}
	defer answer.Body.Close()

	var responses [][]json.RawMessage
	if err := json.NewDecoder(answer.Body).Decode(&responses); err != nil {
		return nil, err
	}
	var users struct{ UserList []string }
	if len(responses) == 0 || len(responses[0]) < 2 {
		return nil, errors.New("Dovecot sends no list of users")
	}
	if err := json.Unmarshal(responses[0][1], &users); err != nil {
		return nil, err
	}
	mailboxes := []string{}
	for _, user := range users.UserList {
		if !strings.HasSuffix(user, "@mailcow.local") {
			mailboxes = append(mailboxes, user)
		}
	}
	return mailboxes, nil
}
