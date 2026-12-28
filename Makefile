.PHONY: clean

clean:
	e2e/clean.sh
	k3d cluster delete shannon-qa 2>/dev/null || true
	docker image rm shannon-terminal 2>/dev/null || true
	rm -rf charts/*/charts site/.next site/out site/node_modules site/AGENTS.md
