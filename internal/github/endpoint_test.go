package github

import (
	"net/url"
	"strings"
	"testing"
)

// TestEndpointURLIsUnchanged: the URL of a target, byte for byte, for names
// with dots, dashes and underscores and for segments with a slash, a space
// and an already escaped slash.
func TestEndpointURLIsUnchanged(t *testing.T) {
	c, err := New("https://api.github.com", "", DefaultMaxPages)
	if err != nil {
		t.Fatal(err)
	}
	cases := []struct {
		name     string
		repo     string
		segments []string
		want     string
	}{
		{"plain", "acme/app", nil, "https://api.github.com/repos/acme/app"},
		{"dots", "acme-co/my.app.v2", nil, "https://api.github.com/repos/acme-co/my.app.v2"},
		{"dashes and underscores", "a1-b2/my_app-x", nil, "https://api.github.com/repos/a1-b2/my_app-x"},
		{"segments", "acme/app", []string{"deployments", "1003", "statuses"},
			"https://api.github.com/repos/acme/app/deployments/1003/statuses"},
		{"slash", "acme/app", []string{"a/b"}, "https://api.github.com/repos/acme/app/a%2Fb"},
		{"space", "acme/app", []string{"prod east"}, "https://api.github.com/repos/acme/app/prod%20east"},
		{"dot segment", "acme/app", []string{".."}, "https://api.github.com/repos/acme"},
		{"single dot", "acme/app", []string{"."}, "https://api.github.com/repos/acme/app"},
		{"empty segment", "acme/app", []string{"", "x"}, "https://api.github.com/repos/acme/app/x"},
		{"trailing empty", "acme/app", []string{"x", ""}, "https://api.github.com/repos/acme/app/x"},
		{"escaped slash", "acme/app", []string{"%2F"}, "https://api.github.com/repos/acme/app/%252F"},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			got, err := c.endpoint(tc.repo, nil, tc.segments...)
			if err != nil {
				t.Fatal(err)
			}
			if got.url.String() != tc.want {
				t.Errorf("want %q, got %q", tc.want, got.url.String())
			}
		})
	}
}

// TestRepositoryNameAlphabetNeedsNoEscape: every character a repository name
// may hold is left as it is by url.PathEscape, so escaping owner and name
// changes no URL, and no character outside that alphabet passes the gate.
func TestRepositoryNameAlphabetNeedsNoEscape(t *testing.T) {
	alphabet := "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._"
	for _, r := range alphabet {
		s := string(r)
		if got := url.PathEscape(s); got != s {
			t.Errorf("PathEscape(%q) = %q", s, got)
		}
	}
	for r := rune(0); r < 128; r++ {
		repo := "a/" + string(r)
		if isRepositoryName(repo) && !strings.ContainsRune(alphabet, r) {
			t.Errorf("isRepositoryName(%q) accepts %q outside the alphabet", repo, r)
		}
	}
}
