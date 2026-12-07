"use client";

import { Fragment, useState } from "react";
import styles from "./styles.module.scss";

type Input = { placeholder: string; label: string };

export function Command({ text, input }: { text: string; input?: Input }) {
  const [copied, setCopied] = useState(false);
  const [value, setValue] = useState("");
  const full = input ? text + (value || input.placeholder) : text;
  const words = text.split(" ");

  async function copy() {
    await navigator.clipboard.writeText(full);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  }

  return (
    <div className={styles.command}>
      <pre className={styles.text}>
        <code>
          {words.map((word, index) => (
            <Fragment key={index}>
              {index > 0 && " "}
              <span className={styles.word}>
                {word}
                {input && index === words.length - 1 && (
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
            </Fragment>
          ))}
        </code>
      </pre>
      <button type="button" className={styles.copy} onClick={copy} aria-live="polite">
        {copied ? "Copied" : "Copy"}
      </button>
    </div>
  );
}
