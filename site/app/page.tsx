import { Command } from "@/components/command";
import { site } from "@/lib/site";
import styles from "./page.module.scss";

const features = [
  {
    title: "Chat on your own model",
    body: "Shannon talks to any OpenAI-compatible server you run. Prompts and answers never leave your network.",
  },
  {
    title: "Web search",
    body: "A private SearXNG is installed beside it, so answers can cite today's web without a search API key.",
  },
  {
    title: "A terminal that runs code",
    body: "Everyone gets an account in a shared terminal with Python, Node, Go, Rust and more, and Shannon works in it for them.",
  },
  {
    title: "Image generation",
    body: "Name a ComfyUI and Shannon draws from the chat, and can call its tools.",
  },
  {
    title: "GitHub as yourself",
    body: "Each developer connects their own GitHub account, and gets a terminal that clones, pushes and opens pull requests as them.",
  },
  {
    title: "Knowledge bases",
    body: "Sync Confluence, Jira and your repositories' docs, and give each project a model that knows them.",
  },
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
};

export default function Home() {
  return (
    <>
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(structuredData) }} />

      <section className={styles.hero}>
        <div className={styles.heroInner}>
          <p className={styles.eyebrow}>Open source · Self-hosted</p>
          <h1 className={styles.title}>
            Your team&rsquo;s AI,
            <br />
            <span className={styles.dim}>running on hardware you own.</span>
          </h1>
          <p className={styles.lead}>
            Shannon is an assistant your whole team shares: it chats on your own model, searches the web, runs code
            and draws, all inside your network. One Helm command installs it.
          </p>
          <div className={styles.install}>
            <Command text={site.installCommand} />
          </div>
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

      <section className={styles.section} aria-labelledby="features">
        <div className={styles.inner}>
          <p className={styles.eyebrow}>What you get</p>
          <h2 id="features" className={styles.heading}>
            Everything a team expects, with nothing sent out.
          </h2>
          <ul className={styles.grid}>
            {features.map((feature) => (
              <li key={feature.title} className={styles.card}>
                <h3 className={styles.cardTitle}>{feature.title}</h3>
                <p className={styles.cardBody}>{feature.body}</p>
              </li>
            ))}
          </ul>
        </div>
      </section>

      <section className={styles.section} aria-labelledby="how">
        <div className={styles.inner}>
          <p className={styles.eyebrow}>How it fits together</p>
          <h2 id="how" className={styles.heading}>
            Two pieces, both yours.
          </h2>
          <ol className={styles.steps}>
            <li className={styles.card}>
              <p className={styles.step}>01</p>
              <h3 className={styles.cardTitle}>A model server</h3>
              <p className={styles.cardBody}>
                Anything that speaks the OpenAI API. <a href={site.llmServer}>llm-server</a> runs open models on your
                own GPUs.
              </p>
            </li>
            <li className={styles.card}>
              <p className={styles.step}>10</p>
              <h3 className={styles.cardTitle}>Shannon</h3>
              <p className={styles.cardBody}>
                A Helm chart on your Kubernetes cluster: the chat, its search engine, its terminal and the setup that
                ties them together.
              </p>
            </li>
            <li className={styles.card}>
              <p className={styles.step}>11</p>
              <h3 className={styles.cardTitle}>Your team</h3>
              <p className={styles.cardBody}>
                People sign in and start working. Accounts, chats and files stay in your cluster.
              </p>
            </li>
          </ol>
        </div>
      </section>

      <section className={styles.section} aria-labelledby="name">
        <div className={styles.narrow}>
          <p className={styles.eyebrow}>The name</p>
          <h2 id="name" className={styles.heading}>
            After Claude Shannon.
          </h2>
          <p className={styles.prose}>
            In 1948, at Bell Labs, Claude Shannon published &ldquo;A Mathematical Theory of Communication&rdquo;. It
            founded information theory and put the bit at its center: the idea that any message can be measured, sent
            and stored as ones and zeros. Everything a language model does rests on it.
          </p>
        </div>
      </section>

      <section className={styles.cta} aria-labelledby="start">
        <div className={styles.narrow}>
          <h2 id="start" className={styles.heading}>
            Run it on your own hardware.
          </h2>
          <p className={styles.prose}>Free and open source, under the Apache 2.0 license.</p>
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
