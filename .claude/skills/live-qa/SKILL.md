---
description: QA which tool Shannon's model reaches for, on a local install against a real model, and judge whether a person asking would get the right one. Use before changing which tools a model is offered, how they are hidden behind search, the system prompt, or the model's settings.
argument-hint: "<values file> [scenario …]"
---

Live QA for Shannon's tool choice: $ARGUMENTS

1. **The model.** A real one, served the way the deployed Shannon's is, never the install test's
   stand-in. The runtime matters as much as the model: llama.cpp lets a model name only a tool it
   was offered, so a model that wants a tool hidden behind search names the nearest one it can
   call, while Ollama lets the hidden name through and shows nothing wrong. `LLM_URL` is the
   server's `/v1` address as the cluster reaches it and `LLM_MODEL` a model it serves.
   `LLM_API_KEY`, when the server wants a key, comes from the person's environment; when
   it is missing, report blocked and say so. Never print it, and never read it from a file.
2. **The install.** The first argument is a Helm values file holding only the settings under QA:
   the model, `openWebui.chatConfig`, `openWebui.defaults`. Never write a private install's
   values, names or hosts into anything public (PRs, issues, commits): this repo is public.
   `LLM_URL=… LLM_MODEL=… e2e/qa-up.sh <values file>`, and again after each change to the file.
   Chat settings an earlier file set stay until a later file sets them again, so when comparing
   files, set the same keys in each.
3. **The scenarios.** Run the ones named after the values file, or every one in
   [scenarios.md](scenarios.md), each with `e2e/ask.sh "<question>"`. It asks six times as a
   person with a terminal, a tool server, web search and memory on, each time in a chat of its
   own. Shannon runs the whole answer, tools included, and each try prints the tools that ran, in
   order, `(refused)` after a call whose arguments were refused, then whether an answer came. One
   `ask.sh` at a time.
4. **Judge what came back.** A try is right when a right tool ran, no wrong tool ran, no call
   was refused, and an answer came. Searching for a tool is not running it: a try that searches and never calls what
   it found is wrong. So is one that reaches for a look-alike (the terminal's search for a search
   of the docs), even when the look-alike could have found the answer. A scenario works when at
   least five of its six tries are right.
5. **Report** in the session: each scenario as works or wrong, with the six lines `ask.sh`
   printed, and which model and server answered. When comparing two values files, a table of both.
6. `make clean` removes the install.
