"""
title: Load found tools
description: A tool that search_tools returned is offered by name on the following model calls.
"""

import json


class Filter:
    def find_tools(self, messages: list) -> dict:
        found = {}
        for message in messages:
            if message.get("role") != "tool":
                continue
            content = message.get("content")
            if isinstance(content, list):
                content = "".join(part.get("text", "") for part in content if isinstance(part, dict))
            try:
                answered = json.loads(content or "")
            except (TypeError, ValueError):
                continue
            if not isinstance(answered, dict):
                continue
            for tool in answered.get("tools") or []:
                if isinstance(tool, dict) and tool.get("name") and "parameters" in tool:
                    found[tool["name"]] = tool
        return found

    async def request(self, body: dict) -> dict:
        offered = body.get("tools")
        if not offered:
            return body
        names = {(tool.get("function") or {}).get("name") for tool in offered}
        for name, tool in self.find_tools(body.get("messages") or []).items():
            if name not in names:
                offered.append({"type": "function", "function": tool})
        return body
