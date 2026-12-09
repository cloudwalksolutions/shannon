export const site = {
  name: "Shannon",
  url: "https://shannon.money",
  tagline: "Your own AI, running on hardware you own, if you want.",
  description:
    "Shannon is an open-source AI assistant for anyone who wants to own their AI, one person, a team or a business: chat on your own model, web search, a terminal that runs code and image generation, on hardware you own, with one Helm command. From CloudWalk Solutions.",
  repo: "https://github.com/cloudwalksolutions/shannon",
  guide: "/docs/install/",
  credits: "/docs/credits/",
  company: { name: "CloudWalk Solutions", url: "https://cloudwalksolutions.com" },
  namesake: "https://www.britannica.com/biography/Claude-Shannon",
  local: [
    { name: "k3d", url: "https://k3d.io", line: "A cluster on this machine.", command: "k3d cluster create shannon" },
    { name: "ollama", url: "https://ollama.com", line: "A model on this machine.", command: "ollama pull qwen3" },
  ],
  components: [
    {
      name: "shannon",
      line: "You want your own AI.",
      app: { name: "Tether", url: "https://docs.openwebui.com/ecosystem/tether", label: "Tether, the desktop app" },
      repo: "https://github.com/cloudwalksolutions/shannon",
    },
    {
      name: "shannon-cli",
      line: "You really want your own AI. And you know what bash is.",
      command: "curl -fsSL https://cloudwalksolutions.dev/shannon | sh",
      repo: "https://github.com/cloudwalksolutions/shannon-cli",
    },
    {
      name: "cllm",
      line: "You have your own LLM servers.",
      command: "curl -fsSL https://cloudwalksolutions.dev/cllm | sh",
      repo: "https://github.com/cloudwalksolutions/llm-server",
    },
    {
      name: "llm-server",
      line: "You want your own LLM servers.",
      command: "git clone https://github.com/cloudwalksolutions/llm-server",
      repo: "https://github.com/cloudwalksolutions/llm-server",
    },
    {
      name: "tars",
      line: "You want a dev-ready machine in minutes.",
      command: "curl -fsSL https://cloudwalksolutions.dev/tars | sh",
      repo: "https://github.com/cloudwalksolutions/machine-setup",
    },
  ],
};
