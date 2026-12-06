import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { listDocs } from "@/lib/docs";
import styles from "./page.module.scss";

type Props = { params: Promise<{ slug: string }> };

export const dynamicParams = false;

export function generateStaticParams() {
  return listDocs().map(({ slug }) => ({ slug }));
}

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { slug } = await params;
  const doc = listDocs().find((candidate) => candidate.slug === slug);
  if (!doc) return {};
  return {
    title: doc.title,
    description: doc.description,
    alternates: { canonical: `/docs/${doc.slug}/` },
    openGraph: { title: doc.title, description: doc.description, url: `/docs/${doc.slug}/`, type: "article" },
  };
}

export default async function DocPage({ params }: Props) {
  const { slug } = await params;
  const docs = listDocs();
  const doc = docs.find((candidate) => candidate.slug === slug);
  if (!doc) notFound();

  return (
    <div className={styles.layout}>
      <nav className={styles.side} aria-label="Docs">
        <p className={styles.sideTitle}>Docs</p>
        <ul>
          {docs.map((entry) => (
            <li key={entry.slug}>
              <Link
                href={`/docs/${entry.slug}/`}
                className={entry.slug === doc.slug ? styles.current : undefined}
                aria-current={entry.slug === doc.slug ? "page" : undefined}
              >
                {entry.title}
              </Link>
            </li>
          ))}
        </ul>
      </nav>
      <article className={styles.article} dangerouslySetInnerHTML={{ __html: doc.html }} />
    </div>
  );
}
