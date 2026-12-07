.PHONY: clean

clean:
	e2e/clean.sh
	docker image rm shannon-terminal 2>/dev/null || true
	rm -rf charts/*/charts site/.next site/out site/node_modules site/AGENTS.md
