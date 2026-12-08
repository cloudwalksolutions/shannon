"use client";

import { Fragment, useState } from "react";
import styles from "./styles.module.scss";

export type Field = { placeholder: string; label: string };
export type Token = string | Field;

type Word = Token[];

function wordsOf(tokens: Token[]): (Word | string)[] {
  const pieces: (Word | string)[] = [];
  let word: Word = [];
  const closeWord = () => {
    if (word.length) pieces.push(word);
    word = [];
  };
  for (const token of tokens) {
    if (typeof token !== "string") {
      word.push(token);
      continue;
    }
    for (const part of token.split(/(\s+)/)) {
      if (/^\s+$/.test(part)) {
        closeWord();
        pieces.push(part);
      } else if (part) {
        word.push(part);
      }
    }
  }
  closeWord();
  return pieces;
}

export function Command({ commands }: { commands: Token[][] }) {
  const [copied, setCopied] = useState(false);
  const [values, setValues] = useState<Record<string, string>>({});

  const typed = (token: Token) => (typeof token === "string" ? token : values[token.label] || token.placeholder);
  const full = commands.map((tokens) => tokens.map(typed).join("")).join("\n");

  async function copy() {
    await navigator.clipboard.writeText(full);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  }

  return (
    <div className={styles.command}>
      <pre className={styles.text}>
        <code>
          {commands.map((tokens, line) => (
            <span key={line} className={styles.line}>
              {wordsOf(tokens).map((piece, index) =>
                typeof piece === "string" ? (
                  <Fragment key={index}>{piece}</Fragment>
                ) : (
                  <span key={index} className={styles.word}>
                    {piece.map((token) =>
                      typeof token === "string" ? (
                        token
                      ) : (
                        <input
                          key={token.label}
                          className={styles.input}
                          aria-label={token.label}
                          placeholder={token.placeholder}
                          size={(values[token.label] || token.placeholder).length}
                          value={values[token.label] ?? ""}
                          onChange={(event) => setValues({ ...values, [token.label]: event.target.value })}
                          spellCheck={false}
                          autoCapitalize="off"
                          autoCorrect="off"
                        />
                      ),
                    )}
                  </span>
                ),
              )}
            </span>
          ))}
        </code>
      </pre>
      <button type="button" className={styles.copy} onClick={copy} aria-live="polite">
        {copied ? "Copied" : "Copy"}
      </button>
    </div>
  );
}
