export const site = {
  name: "Shannon",
  url: "https://shannon.money",
  tagline: "Your team's AI, running on hardware you own.",
  description:
    "Shannon is an open-source AI assistant your team installs on its own hardware: chat on your own model, web search, a terminal that runs code and image generation, with one Helm command. From CloudWalk Solutions.",
  repo: "https://github.com/cloudwalksolutions/shannon",
  guide: "/docs/install/",
  installCommand:
    "helm install shannon oci://ghcr.io/cloudwalksolutions/charts/shannon \\\n  --set open-webui.openaiBaseApiUrl=https://your-llm-server/v1",
  company: { name: "CloudWalk Solutions", url: "https://cloudwalksolutions.com" },
  tools: [
    {
      name: "shannon-cli",
      line: "A coding agent in your terminal, on Shannon's model, signed in as you.",
      install: "curl -fsSL https://cloudwalksolutions.dev/shannon | sh",
      repo: "https://github.com/cloudwalksolutions/shannon-cli",
    },
    {
      name: "llm-server + cllm",
      line: "Runs open models on your own GPUs; cllm asks them from any terminal or agent.",
      install: "curl -fsSL https://cloudwalksolutions.dev/cllm | sh",
      repo: "https://github.com/cloudwalksolutions/llm-server",
    },
    {
      name: "tars",
      line: "The installer and workstation setup: tools, dotfiles and git identities from one binary.",
      install: "curl -fsSL https://cloudwalksolutions.dev/tars | sh",
      repo: "https://github.com/cloudwalksolutions/machine-setup",
    },
  ],
};
