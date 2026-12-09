"use client";

import { useState } from "react";
import { Command, type Token } from "@/components/command";
import styles from "./styles.module.scss";

const options = [
  { id: "apiKey", label: "API key", hint: "Your model server wants an API key" },
  { id: "comfyui", label: "ComfyUI", hint: "Draw with a ComfyUI you run" },
  { id: "smallTerminal", label: "Small terminal", hint: "A 3 GB lighter terminal image, with fewer toolchains" },
] as const;

type Option = (typeof options)[number]["id"];

const secrets: Record<Option, Token[] | null> = {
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
  smallTerminal: null,
};

const flags: Record<Option, Token[]> = {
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

const install: Token[] = [
  "helm install shannon \\\n  oci://ghcr.io/cloudwalksolutions/charts/shannon \\\n  --set open-webui.openaiBaseApiUrl=",
  { placeholder: "https://your-llm-server/v1", label: "Your model server's URL" },
];

export function Install() {
  const [chosen, setChosen] = useState<Option[]>([]);
  const picked = options.map((option) => option.id).filter((id) => chosen.includes(id));

  const toggle = (id: Option) =>
    setChosen(chosen.includes(id) ? chosen.filter((other) => other !== id) : [...chosen, id]);

  return (
    <div className={styles.install}>
      <p className={styles.step}>No cluster yet? k3d makes one on this machine</p>
      <Command commands={[["k3d cluster create shannon"]]} />
      <fieldset className={styles.options}>
        <legend className={styles.step}>Then install, with</legend>
        {options.map((option) => (
          <label key={option.id} className={styles.option} title={option.hint}>
            <input type="checkbox" checked={chosen.includes(option.id)} onChange={() => toggle(option.id)} />
            {option.label}
          </label>
        ))}
      </fieldset>
      <Command
        commands={[
          ...picked.flatMap((id) => (secrets[id] ? [secrets[id]] : [])),
          [...install, ...picked.flatMap((id) => flags[id])],
        ]}
      />
    </div>
  );
}
