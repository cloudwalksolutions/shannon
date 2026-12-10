import fs from "node:fs";
import path from "node:path";
import matter from "gray-matter";
import { Marked, Renderer } from "marked";

const directory = path.join(process.cwd(), "..", "docs");

const marked = new Marked({
  renderer: {
    link(token) {
      const html = Renderer.prototype.link.call(this, token);
      if (!/^https?:\/\//.test(token.href)) return html;
      return html.replace("<a ", '<a target="_blank" rel="noopener noreferrer" ');
    },
  },
});

export type Doc = { slug: string; title: string; description: string; order: number; html: string };

function readDoc(file: string): Doc {
  const slug = file.replace(/\.md$/, "");
  const { data, content } = matter(fs.readFileSync(path.join(directory, file), "utf8"));
  for (const field of ["title", "description", "order"]) {
    if (data[field] === undefined) throw new Error(`docs/${file} has no ${field} in its front matter`);
  }
  return {
    slug,
    title: data.title,
    description: data.description,
    order: data.order,
    html: marked.parse(content, { async: false }),
  };
}

export function listDocs(): Doc[] {
  return fs
    .readdirSync(directory)
    .filter((file) => file.endsWith(".md"))
    .map(readDoc)
    .sort((a, b) => a.order - b.order);
}
