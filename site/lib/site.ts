export const site = {
  name: "Shannon",
  url: "https://shannon.money",
  tagline: "Your own AI, running on hardware you own, if you want.",
  description:
    "Shannon is an open-source AI assistant for anyone who wants to own their AI, one person, a team or a business: chat on your own model, web search, a terminal that runs code and image generation, on hardware you own, with one Helm command. From CloudWalk Solutions.",
  repo: "https://github.com/cloudwalksolutions/shannon",
  guide: "/docs/install/",
  company: { name: "CloudWalk Solutions", url: "https://cloudwalksolutions.com" },
  components: [
    {
      name: "tars",
      line: "One binary sets up your machine, your coding agents, shannon‑cli and cllm.",
      command: "curl -fsSL https://cloudwalksolutions.dev/tars | sh",
      repo: "https://github.com/cloudwalksolutions/machine-setup",
    },
    {
      name: "llm-server",
      line: "You want your own LLM servers.",
      command: "git clone https://github.com/cloudwalksolutions/llm-server",
      repo: "https://github.com/cloudwalksolutions/llm-server",
    },
    {
      name: "cllm",
      line: "You have your own LLM servers.",
      command: "curl -fsSL https://cloudwalksolutions.dev/cllm | sh",
      repo: "https://github.com/cloudwalksolutions/llm-server",
    },
    {
      name: "Shannon",
      line: "You want your own AI.",
      command:
        "helm install shannon \\\n  oci://ghcr.io/cloudwalksolutions/charts/shannon \\\n  --set open-webui.openaiBaseApiUrl=",
      input: { placeholder: "https://your-llm-server/v1", label: "Your model server's URL" },
      repo: "https://github.com/cloudwalksolutions/shannon",
    },
    {
      name: "shannon-cli",
      line: "You haven't given up on humans owning code yet!",
      command: "curl -fsSL https://cloudwalksolutions.dev/shannon | sh",
      repo: "https://github.com/cloudwalksolutions/shannon-cli",
    },
  ],
};
