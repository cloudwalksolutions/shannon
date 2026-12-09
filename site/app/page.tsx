import { Command } from "@/components/command";
import { Install } from "@/components/install";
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

      <div className={styles.page}>
        <div className={styles.intro}>
          <section className={styles.hero}>
            <p className={styles.eyebrow}>Open source · Self-hosted · Sovereign</p>
            <h1 className={styles.title}>
              Your own AI,
              <br />
              <span className={styles.dim}>running on hardware you own,</span>
              <br />
              <span className={styles.soft}>if you want.</span>
            </h1>
            <p className={styles.lead}>
              For anyone who wants to own their AI: one person, a team or a whole business. It chats on your own
              model, searches the web, runs code and draws, all inside your network.
            </p>
            <div className={styles.actions}>
              <a className={styles.primary} href={site.guide}>
                Install guide
              </a>
              <a className={styles.secondary} href={site.repo}>
                View on GitHub
              </a>
            </div>
          </section>

          <section aria-labelledby="local">
            <h2 id="local" className={styles.eyebrow}>
              To try it on this machine
            </h2>
            <ul className={styles.list}>
              {site.local.map((tool) => (
                <li key={tool.name} className={styles.component}>
                  <div className={styles.head}>
                    <h3 className={styles.name}>
                      <a href={tool.url}>{tool.name}</a>
                    </h3>
                    <p className={styles.line}>{tool.line}</p>
                  </div>
                  <Command commands={[[tool.command]]} />
                </li>
              ))}
            </ul>
            <p className={styles.caution}>
              Not recommended for production use. On Linux, start Ollama with <code>OLLAMA_HOST=0.0.0.0</code> so the
              cluster can reach it.
            </p>
          </section>
        </div>

        <section className={styles.components} aria-labelledby="components">
          <h2 id="components" className={styles.eyebrow}>
            Each one works alone
          </h2>
          <ul className={styles.list}>
            {site.components.map((component) => (
              <li key={component.name} className={styles.component}>
                <div className={styles.head}>
                  <h3 className={styles.name}>{component.name}</h3>
                  <p className={styles.line}>{component.line}</p>
                  <span className={styles.corner}>
                    {component.app && (
                      <a href={component.app.url} className={styles.app} aria-label={component.app.label}>
                        {component.app.name}
                      </a>
                    )}
                    <a href={component.repo} className={styles.icon} aria-label={`${component.name} on GitHub`}>
                      <GitHub size={16} />
                    </a>
                  </span>
                </div>
                {component.command ? <Command commands={[[component.command]]} /> : <Install />}
              </li>
            ))}
          </ul>
        </section>
      </div>
    </>
  );
}
