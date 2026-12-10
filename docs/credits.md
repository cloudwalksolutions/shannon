---
title: Credits
description: The open-source projects Shannon and the tools around it are built on, with a link to each.
order: 4
---

# Credits

Shannon and the tools around it leverage other open-source projects. These are the ones each of
ours runs on, with thanks to everyone who builds and maintains them.

## shannon

| Project | What it is to Shannon |
|---------|-----------------------|
| [Open WebUI](https://github.com/open-webui/open-webui) | The chat itself: accounts, models, knowledge, tools and the API Shannon is set up through. |
| [Open Terminal](https://github.com/open-webui/open-terminal) | The terminal that runs code, one account per person. |
| [SearXNG](https://github.com/searxng/searxng) | The private search engine behind web search. |
| [ComfyUI](https://github.com/comfyanonymous/ComfyUI) | Image generation, when you name one. |
| [Helm](https://helm.sh) and [Kubernetes](https://kubernetes.io) | What the one install command runs on. |

## shannon-cli

| Project | What it is to shannon-cli |
|---------|---------------------------|
| [pi coding agent](https://www.npmjs.com/package/@earendil-works/pi-coding-agent) | The coding agent every session runs. |
| [Ollama](https://ollama.com) | Local models, for when Shannon cannot be reached. |
| [cloudflared](https://github.com/cloudflare/cloudflared) | Signing in through Cloudflare Access. |
| [Playwright MCP](https://github.com/microsoft/playwright-mcp) | Driving a browser from a session. |
| [lazygit](https://github.com/jesseduffield/lazygit) | Git, two keys away in devloop. |
| [Claude Code](https://claude.com/claude-code) | The agent a session can hand a task to. |

## cllm and llm-server

| Project | What it is to llm-server |
|---------|--------------------------|
| [llama.cpp](https://github.com/ggml-org/llama.cpp) | Serves the models, one instance each, behind the OpenAI API. |
| [whisper.cpp](https://github.com/ggml-org/whisper.cpp) | Transcription. |
| [ComfyUI](https://github.com/comfyanonymous/ComfyUI) | Images and short clips. |
| [nginx](https://nginx.org) | Routes each request to the instance serving its model. |
| [cloudflared](https://github.com/cloudflare/cloudflared) | Reaching the server from outside, when you want that. |
| [ffmpeg](https://ffmpeg.org) | Decoding the pictures and video the models read. |
| [Ollama](https://ollama.com) | An alternative server its installer can set up. |
| [k6](https://k6.io) | The load test the benchmark runs. |

## tars

| Project | What it is to tars |
|---------|--------------------|
| [Homebrew](https://brew.sh) | Installs the tools on macOS. |
| [Neovim](https://neovim.io) | The editor it configures. |
| [Byobu](https://www.byobu.org) | The terminal sessions it manages, one per project. |
| [Oh My Zsh](https://ohmyz.sh) and [Powerlevel10k](https://github.com/romkatv/powerlevel10k) | The shell it sets up. |
| [Nerd Fonts](https://www.nerdfonts.com) | The Hack font it installs for the terminal. |

## This site

[Next.js](https://nextjs.org), built with [yarn](https://yarnpkg.com).

## The languages they are written in

| Language | What we write in it |
|----------|---------------------|
| [Go](https://go.dev) | The heart of all four: shannon's GitHub proxy, shannon-cli, llm-server and tars. |
| [TypeScript](https://www.typescriptlang.org) | shannon-cli's sessions and this site. |
| [Bash](https://www.gnu.org/software/bash/) | The scripts the charts run at install, and llm-server's setup. |
| [Python](https://www.python.org) | llm-server's ComfyUI tools and its client library. |
| [Lua](https://www.lua.org) | The Neovim setup tars installs. |
