package templates

import (
	"strings"
	"testing"
)

// The CI snippet installs a prebuilt binary, with the installer from the same release,
// and falls back to the newest installer and release when there's no release to pin.
func TestCISnippetInstallsTheBinary(t *testing.T) {
	for version, want := range map[string]string{
		"v0.1.1": "grepdry/v0.1.1/install.sh | sh -s -- v0.1.1",
		"latest": "grepdry/main/install.sh | sh -s -- latest",
	} {
		out, ok := Render("ci", Vars{OutDir: "docs/code-index", Version: version})
		if !ok || !strings.Contains(out, want) {
			t.Errorf("version %s: want %q in\n%s", version, want, out)
		}
		if strings.Contains(out, "setup-go") || strings.Contains(out, "{{") {
			t.Errorf("version %s: snippet still needs Go or has a placeholder:\n%s", version, out)
		}
	}
}
