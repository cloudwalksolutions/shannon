import { GitHub, Mark } from "@/components/mark";
import { site } from "@/lib/site";
import styles from "./styles.module.scss";

export function Footer() {
  return (
    <footer className={styles.footer}>
      <div className={styles.inner}>
        <div className={styles.about}>
          <Mark />
          <p className={styles.line}>
            Built by <a href={site.company.url}>{site.company.name}</a>. Free and open source under Apache 2.0.
          </p>
        </div>
        <nav className={styles.links} aria-label="Footer">
          <a href={site.guide}>Docs</a>
          {site.tools.map((tool) => (
            <a key={tool.name} href={tool.repo}>
              {tool.name}
            </a>
          ))}
          <a href={`${site.repo}/blob/main/LICENSE`}>License</a>
          <a href={site.repo} className={styles.icon} aria-label="Shannon on GitHub">
            <GitHub />
          </a>
        </nav>
      </div>
    </footer>
  );
}
