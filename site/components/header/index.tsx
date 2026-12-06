import Link from "next/link";
import { Mark } from "@/components/mark";
import { site } from "@/lib/site";
import styles from "./styles.module.scss";

export function Header() {
  return (
    <header className={styles.header}>
      <div className={styles.bar}>
        <Link href="/" className={styles.home} aria-label="Shannon, home">
          <Mark />
        </Link>
        <nav className={styles.nav} aria-label="Main">
          <Link href={site.guide}>Docs</Link>
          <a href={site.repo}>GitHub</a>
        </nav>
      </div>
    </header>
  );
}
