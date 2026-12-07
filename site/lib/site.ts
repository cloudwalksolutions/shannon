export const site = {
  name: "Shannon",
  url: "https://shannon.money",
  tagline: "Your team's AI, running on hardware you own.",
  description:
    "Shannon is an open-source AI assistant your team installs on its own hardware: chat on your own model, web search, a terminal that runs code and image generation, with one Helm command. From CloudWalk Solutions.",
  repo: "https://github.com/cloudwalksolutions/shannon",
  guide: "/docs/install/",
  company: { name: "CloudWalk Solutions", url: "https://cloudwalksolutions.com" },
  features: [
    "Chat on your own model",
    "Web search",
    "A terminal that runs code",
    "Image generation",
    "GitHub as yourself",
    "Knowledge bases",
  ],
  components: [
    {
      name: "llm-server",
      line: "Open models on your own GPUs, behind the OpenAI API.",
      command: "git clone https://github.com/cloudwalksolutions/llm-server",
      repo: "https://github.com/cloudwalksolutions/llm-server",
    },
    {
      name: "cllm",
      line: "Asks those models from any terminal or coding agent.",
      command: "curl -fsSL https://cloudwalksolutions.dev/cllm | sh",
      repo: "https://github.com/cloudwalksolutions/llm-server",
    },
    {
      name: "Shannon",
      line: "The chat your whole team shares, on any OpenAI-compatible server.",
      command: "helm install shannon oci://ghcr.io/cloudwalksolutions/charts/shannon --set open-webui.openaiBaseApiUrl=",
      input: { placeholder: "https://your-llm-server/v1", label: "Your model server's URL" },
      repo: "https://github.com/cloudwalksolutions/shannon",
    },
    {
      name: "shannon-cli",
      line: "A coding agent in your terminal, on Shannon's model, signed in as you.",
      command: "curl -fsSL https://cloudwalksolutions.dev/shannon | sh",
      repo: "https://github.com/cloudwalksolutions/shannon-cli",
    },
  ],
  tars: {
    name: "tars",
    line: "Sets up a workstation and installs shannon-cli and cllm.",
    command: "curl -fsSL https://cloudwalksolutions.dev/tars | sh",
    repo: "https://github.com/cloudwalksolutions/machine-setup",
  },
};
