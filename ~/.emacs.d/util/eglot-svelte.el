;;; eglot-svelte.el --- VS Code bundled Svelte server -*- lexical-binding: t; -*-

(defun eglot-svelte-command ()
  "Use VS Code's bundled Svelte server when available."
  (let* ((remote (file-remote-p default-directory))
         (pattern (concat remote
                          (if remote
                              "~/.vscode-server/extensions/"
                            "~/.vscode/extensions/")
                          "svelte.svelte-vscode-*/node_modules/"
                          "svelte-language-server/bin/server.js"))
         (server (car (sort (file-expand-wildcards pattern)
                            (lambda (a b) (string-version-lessp b a))))))
    (cond
     ((and server (executable-find "node" remote))
      (list "node" (file-local-name server) "--stdio"))
     ((executable-find "npx" remote)
      '("npx" "--no-install" "svelteserver" "--stdio")))))

(provide 'eglot-svelte)
;;; eglot-svelte.el ends here
