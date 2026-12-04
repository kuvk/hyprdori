-- [section] headers in conf files (pacman.conf, Hyprdori's packages/*.conf), colored as titles
vim.cmd([=[syntax match confSection /^\s*\[[^]]\+\]/]=])
vim.cmd("highlight default link confSection Title")
