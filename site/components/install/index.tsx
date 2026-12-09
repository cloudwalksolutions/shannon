"use client";

import { useState } from "react";
import { Command, type Token } from "@/components/command";
import styles from "./styles.module.scss";

type Option = "endpoint" | "apiKey" | "comfyui" | "smallTerminal";

const options: { id: Option; label: string; hint: string; within?: Option }[] = [
  { id: "endpoint", label: "API endpoint", hint: "Your own OpenAI-compatible server, in place of Ollama on this machine" },
  { id: "apiKey", label: "with a key", hint: "Your server wants an API key", within: "endpoint" },
  { id: "comfyui", label: "ComfyUI", hint: "Draw with a ComfyUI you run" },
  { id: "smallTerminal", label: "Small terminal", hint: "A 3 GB lighter terminal image, with fewer toolchains" },
];

const secrets: Partial<Record<Option, Token[]>> = {
  apiKey: [
    "kubectl create secret generic llm \\\n  --from-literal=api-key=",
    { placeholder: "your-key", label: "Your model server's API key" },
  ],
  comfyui: [
    "kubectl create secret generic shannon \\\n  --from-literal=comfyui-api-key=",
    { placeholder: "your-key", label: "ComfyUI's API key" },
    " \\\n  --from-literal=comfyui-mcp-key=",
    { placeholder: "your-key", label: "ComfyUI's MCP key" },
  ],
};

const flags: Partial<Record<Option, Token[]>> = {
  apiKey: [
    " \\\n  --set open-webui.openaiApiKeyExistingSecret=llm \\\n  --set open-webui.openaiApiKeyExistingSecretKey=api-key",
  ],
  comfyui: [
    " \\\n  --set comfyui.url=",
    { placeholder: "https://your-comfyui", label: "Your ComfyUI's URL" },
    " \\\n  --set comfyui.apiKeyKey=comfyui-api-key \\\n  --set comfyui.mcpKeyKey=comfyui-mcp-key",
  ],
  smallTerminal: [" \\\n  --set terminal.image=ghcr.io/open-webui/open-terminal:0.18.6"],
};

const install =
  "helm install shannon \\\n  oci://ghcr.io/cloudwalksolutions/charts/shannon \\\n  --set open-webui.openaiBaseApiUrl=";
const ollamaOnThisMachine = "http://host.k3d.internal:11434/v1";
const endpoint: Token = { placeholder: "https://your-llm-server/v1", label: "Your model server's URL" };

export function Install() {
  const [chosen, setChosen] = useState<Option[]>([]);
  const offered = options.filter((option) => !option.within || chosen.includes(option.within));
  const picked = offered.map((option) => option.id).filter((id) => chosen.includes(id));

  const toggle = (id: Option) =>
    setChosen(chosen.includes(id) ? chosen.filter((other) => other !== id) : [...chosen, id]);

  return (
    <div className={styles.install}>
      <p className={styles.step}>
        To try it on this machine, not for production. On Linux, start Ollama with <code>OLLAMA_HOST=0.0.0.0</code>.
      </p>
      <Command commands={[["k3d cluster create shannon && ollama pull qwen3"]]} />
      <fieldset className={styles.options}>
        <legend className={styles.step}>Install with</legend>
        {offered.map((option) => (
          <label key={option.id} className={styles.option} title={option.hint}>
            <input type="checkbox" checked={chosen.includes(option.id)} onChange={() => toggle(option.id)} />
            {option.label}
          </label>
        ))}
      </fieldset>
      <Command
        commands={[
          ...picked.flatMap((id) => (secrets[id] ? [secrets[id]] : [])),
          [
            install,
            picked.includes("endpoint") ? endpoint : ollamaOnThisMachine,
            ...picked.flatMap((id) => flags[id] ?? []),
          ],
        ]}
      />
    </div>
  );
}
