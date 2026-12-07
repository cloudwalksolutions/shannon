import { Command } from "@/components/command";
import { GitHub } from "@/components/mark";
import { site } from "@/lib/site";
import styles from "./page.module.scss";

const structuredData = {
  "@context": "https://schema.org",
  "@type": "SoftwareApplication",
  name: site.name,
  description: site.description,
  url: site.url,
  applicationCategory: "DeveloperApplication",
  operatingSystem: "Kubernetes",
  license: "https://www.apache.org/licenses/LICENSE-2.0",
  codeRepository: site.repo,
  offers: { "@type": "Offer", price: "0", priceCurrency: "USD" },
  author: { "@type": "Organization", name: site.company.name, url: site.company.url },
  publisher: { "@type": "Organization", name: site.company.name, url: site.company.url },
};

export default function Home() {
  return (
    <>
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(structuredData) }} />

      <section className={styles.hero}>
        <div className={styles.heroInner}>
          <p className={styles.eyebrow}>Open source · Self-hosted · Sovereign</p>
          <h1 className={styles.title}>
            Your team&rsquo;s AI,
            <br />
            <span className={styles.dim}>running on hardware you own.</span>
          </h1>
          <p className={styles.lead}>
            An assistant your whole team shares: it chats on your own model, searches the web, runs code and draws,
            all inside your network.
          </p>
          <div className={styles.actions}>
            <a className={styles.primary} href={site.guide}>
              Install guide
            </a>
            <a className={styles.secondary} href={site.repo}>
              View on GitHub
            </a>
          </div>
        </div>
      </section>

      <section className={styles.section} aria-labelledby="components">
        <div className={styles.inner}>
          <h2 id="components" className={styles.eyebrow}>
            Four components, each one works alone
          </h2>
          <ol className={styles.components}>
            {site.components.map((component, index) => (
              <li key={component.name} className={styles.component}>
                <div className={styles.head}>
                  <span className={styles.number}>{String(index + 1).padStart(2, "0")}</span>
                  <h3 className={styles.name}>{component.name}</h3>
                  <a href={component.repo} className={styles.icon} aria-label={`${component.name} on GitHub`}>
                    <GitHub size={16} />
                  </a>
                  <p className={styles.line}>{component.line}</p>
                </div>
                <Command text={component.command} input={component.input} />
              </li>
            ))}
          </ol>
          <p className={styles.eyebrow}>On your machine</p>
          <div className={styles.component}>
            <div className={styles.head}>
              <h3 className={styles.name}>{site.tars.name}</h3>
              <a href={site.tars.repo} className={styles.icon} aria-label={`${site.tars.name} on GitHub`}>
                <GitHub size={16} />
              </a>
              <p className={styles.line}>{site.tars.line}</p>
            </div>
            <Command text={site.tars.command} />
          </div>
        </div>
      </section>
    </>
  );
}
