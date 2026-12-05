// SPDX-FileCopyrightText: © 2026 Nfrastack <code@nfrastack.com>
//
// SPDX-License-Identifier: MIT

// Usage: nfx traefik snippet-cleanup
package main

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
)

func main() {
	dir := strings.TrimSuffix(os.Getenv("CONFIG_CUSTOM_PATH"), "/")
	if dir == "" {
		fail("CONFIG_CUSTOM_PATH is required")
	}
	snippetsDir := os.Getenv("SNIPPETS_DIR")
	if snippetsDir == "" {
		snippetsDir = "/container/data/traefik/snippets"
	}
	snippetsDir = filepath.Clean(snippetsDir)

	entries, err := os.ReadDir(dir)
	if err != nil {
		if os.IsNotExist(err) {
			return
		}
		fail("read %s: %v", dir, err)
	}

	for _, e := range entries {
		path := filepath.Join(dir, e.Name())
		fi, err := os.Lstat(path)
		if err != nil || fi.Mode()&os.ModeSymlink == 0 {
			continue
		}
		target, err := os.Readlink(path)
		if err != nil {
			continue
		}
		if !filepath.IsAbs(target) {
			target = filepath.Join(dir, target)
		}
		target = filepath.Clean(target)
		if target != snippetsDir && !strings.HasPrefix(target, snippetsDir+"/") {
			continue
		}
		if _, err := os.Stat(path); err == nil {
			continue // target still exists; the snippets step manages valid links
		}
		if err := os.Remove(path); err != nil {
			fmt.Fprintf(os.Stderr, "warning: remove stale snippet link %s: %v\n", path, err)
			continue
		}
		fmt.Printf("removed stale snippet link %s -> %s\n", path, target)
	}
}

func fail(format string, a ...any) {
	fmt.Fprintf(os.Stderr, format+"\n", a...)
	os.Exit(1)
}
