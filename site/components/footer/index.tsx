import { Mark } from "@/components/mark";
import { site } from "@/lib/site";
import styles from "./styles.module.scss";

export function Footer() {
  return (
    <footer className={styles.footer}>
      <div className={styles.inner}>
        <div>
          <Mark />
          <p className={styles.line}>{site.tagline}</p>
        </div>
        <nav className={styles.links} aria-label="Footer">
          <a href={site.guide}>Install</a>
          <a href={site.repo}>GitHub</a>
          <a href={site.llmServer}>llm-server</a>
          <a href={`${site.repo}/blob/main/LICENSE`}>License</a>
        </nav>
      </div>
    </footer>
  );
}
