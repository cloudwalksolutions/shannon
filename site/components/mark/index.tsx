import styles from "./styles.module.scss";

export function Bits({ size = 24 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" aria-hidden="true">
      <rect x="5" y="3" width="2" height="8" fill="currentColor" />
      <rect x="15" y="4" width="4" height="6" rx="2" stroke="currentColor" strokeWidth="2" />
      <rect x="4" y="14" width="4" height="6" rx="2" stroke="currentColor" strokeWidth="2" />
      <rect x="16" y="13" width="2" height="8" fill="currentColor" />
    </svg>
  );
}

export function Mark() {
  return (
    <span className={styles.mark}>
      <Bits />
      <span className={styles.wordmark}>Shannon</span>
    </span>
  );
}
