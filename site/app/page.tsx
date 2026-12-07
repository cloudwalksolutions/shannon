import { Command } from "@/components/command";
import { GitHub } from "@/components/mark";
import { site } from "@/lib/site";
import styles from "./page.module.scss";

const features = [
  "Chat on your own model",
  "Web search",
  "A terminal that runs code",
  "Image generation",
  "GitHub as yourself",
  "Knowledge bases",
];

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

      <section className={styles.hero} aria-labelledby="features">
        <div className={styles.heroInner}>
          <div className={styles.pitch}>
            <p className={styles.eyebrow}>Open source · Self-hosted · Sovereign</p>
            <h1 className={styles.title}>
              Your team&rsquo;s AI,
              <br />
              <span className={styles.dim}>running on hardware you own.</span>
            </h1>
            <p className={styles.lead}>
              An assistant your whole team shares: it chats on your own model, searches the web, runs code and
              draws, all inside your network.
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
          <div className={styles.setup}>
            <Command text={site.installCommand} />
            <h2 id="features" className={styles.eyebrow}>
              What you get
            </h2>
            <ul className={styles.chips}>
              {features.map((feature) => (
                <li key={feature} className={styles.chip}>
                  {feature}
                </li>
              ))}
            </ul>
          </div>
        </div>
      </section>

      <section className={styles.section} aria-labelledby="tools">
        <div className={styles.inner}>
          <p className={styles.eyebrow}>How it fits together</p>
          <h2 id="tools" className={styles.heading}>
            Shannon, and the tools around it.
          </h2>
          <ul className={styles.tools}>
            {site.tools.map((tool) => (
              <li key={tool.name} className={styles.tool}>
                <div className={styles.toolHead}>
                  <h3 className={styles.toolTitle}>{tool.name}</h3>
                  <a href={tool.repo} className={styles.icon} aria-label={`${tool.name} on GitHub`}>
                    <GitHub />
                  </a>
                </div>
                <p className={styles.toolBody}>{tool.line}</p>
                <Command text={tool.install} />
              </li>
            ))}
          </ul>
        </div>
      </section>

      <section className={styles.cta} aria-labelledby="start">
        <div className={styles.ctaInner}>
          <div>
            <h2 id="start" className={styles.heading}>
              Run it on your own hardware.
            </h2>
            <p className={styles.note}>
              Named after Claude Shannon, whose 1948 paper founded information theory and put the bit at its
              center.
            </p>
          </div>
          <div className={styles.actions}>
            <a className={styles.primary} href={site.guide}>
              Install Shannon
            </a>
            <a className={styles.secondary} href={site.repo}>
              Read the code
            </a>
          </div>
        </div>
      </section>
    </>
  );
}
