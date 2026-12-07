import { GitHub, Mark } from "@/components/mark";
import { site } from "@/lib/site";
import styles from "./styles.module.scss";

const repos = site.components.filter(
  (entry, index, all) => entry.repo !== site.repo && all.findIndex((other) => other.repo === entry.repo) === index,
);

export function Footer() {
  return (
    <footer className={styles.footer}>
      <div className={styles.inner}>
        <div className={styles.about}>
          <Mark />
          <p className={styles.line}>
            Built by <a href={site.company.url}>{site.company.name}</a>. After Claude Shannon, 1948. Apache 2.0.
          </p>
        </div>
        <nav className={styles.links} aria-label="Footer">
          <a href={site.guide}>Docs</a>
          {repos.map((entry) => (
            <a key={entry.repo} href={entry.repo}>
              {entry.name}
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
