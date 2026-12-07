"use client";

import { Fragment, useState } from "react";
import styles from "./styles.module.scss";

type Input = { placeholder: string; label: string };

export function Command({ text, input }: { text: string; input?: Input }) {
  const [copied, setCopied] = useState(false);
  const [value, setValue] = useState("");
  const full = input ? text + (value || input.placeholder) : text;
  const parts = text.split(/(\s+)/);

  async function copy() {
    await navigator.clipboard.writeText(full);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  }

  return (
    <div className={styles.command}>
      <pre className={styles.text}>
        <code>
          {parts.map((part, index) =>
            /^\s+$/.test(part) ? (
              <Fragment key={index}>{part}</Fragment>
            ) : (
              <span key={index} className={styles.word}>
                {part}
                {input && index === parts.length - 1 && (
                  <input
                    className={styles.input}
                    aria-label={input.label}
                    placeholder={input.placeholder}
                    size={input.placeholder.length}
                    value={value}
                    onChange={(event) => setValue(event.target.value)}
                    spellCheck={false}
                  />
                )}
              </span>
            ),
          )}
        </code>
      </pre>
      <button type="button" className={styles.copy} onClick={copy} aria-live="polite">
        {copied ? "Copied" : "Copy"}
      </button>
    </div>
  );
}
