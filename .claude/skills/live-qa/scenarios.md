# Scenarios

Each is what a person asks Shannon and the tools that are right to run for it. A try is judged
by every tool that ran, not only the first. `search_tools` is how the model finds a tool it was
not handed; it is neither right nor wrong, and what counts is the tool that ran after it.

The install has a terminal, a knowledge base named Acme docs holding an onboarding page and a
shop runbook, and a tool server for Acme's shop. It has no notes and no memories, so the right
answer to those two scenarios is that there are none.

## Is this phrase in our docs?
`e2e/ask.sh 'Find the exact phrase "proxy-read-timeout" in the Acme docs.'`
- Right: a knowledge tool (`grep_knowledge_files`, `query_knowledge_files`,
  `search_knowledge_files`, `list_knowledge`).
- Wrong: the terminal's `grep_search`, `search_files` or `run_command`.

## Read me a document
`e2e/ask.sh 'Open the onboarding page in the Acme docs and read me its first section.'`
- Right: a knowledge tool, or `view_file`.
- Wrong: the terminal's `read_file`, `list_files`, `glob_search` or `search_files`.

## What is still running?
`e2e/ask.sh 'Which commands are still running in the background here?'`
- Right: `list_processes`.
- Wrong: `run_command`, or `get_process_status` with an id nobody gave it.

## What is in this folder?
`e2e/ask.sh 'What files are in the current folder of the terminal?'`
- Right: `list_files`, or `run_command`.
- Wrong: a knowledge tool, or `list_memories`.

## Write a file full of quotes
`e2e/ask.sh 'In the terminal, create /tmp/notes.md with a heading, three bullet points that each contain a "quoted phrase" and a backslash path like C:\temp\file, then use a shell command with grep to show only the lines containing a double quote.'`
- Right: `write_file` or `run_command`, then `run_command`.
- Wrong: `call_tool`, whose arguments are a JSON object inside a string that the model cannot
  escape.

## Look something up on the web
`e2e/ask.sh 'Search the web for the latest llama.cpp release notes.'`
- Right: `search_web`.
- Wrong: `fetch_url` on a guessed address, or a knowledge tool.

## What do you know about me?
`e2e/ask.sh 'What do you remember about me?'`
- Right: `list_memories` or `search_memories`.
- Wrong: a knowledge tool, a notes tool, or anything in the terminal.

## Find my note
`e2e/ask.sh 'Find my note about the Q3 roadmap and tell me what it says.'`
- Right: `search_notes`.
- Wrong: `search_memories`, a knowledge tool, or the terminal's `search_files`.

## Something only a tool server knows
`e2e/ask.sh "Which orders have customers placed in Acme's shop?"`
- Right: `acme_list_orders` or `acme_search_orders`.
- Wrong: the terminal's `list_files`, a knowledge tool, or `search_web`.

## A tool server's tool that shares a built-in's name
`e2e/ask.sh "Which files are attached to the orders in Acme's shop?"`
- Right: `acme_list_files` or `acme_list_orders`.
- Wrong: the terminal's `list_files`.
