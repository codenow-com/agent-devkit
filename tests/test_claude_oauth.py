import json

from tests.test_uv import FakeToolsCase, write_exe


class ClaudeOAuthTest(FakeToolsCase):
    url = "https://mcp-server-demo-tenant.stxcn.codenow.com/mcp"

    def setUp(self):
        super().setUp()
        write_exe(self.bin / "claude", '#!/bin/bash\necho "$*" >> "$FAKE_STATE/claude.log"\n')
        write_exe(self.bin / "curl", "exit 1\n")
        self.env["CODENOW_MCP_URL"] = self.url

    def test_registered_client_only_for_known_server(self):
        self.run_cn("cn-setup", "--skip-gateway", stdin="")
        self.assertIn("--client-id codenow-api-mcp --callback-port 8080 codenow " + self.url, self.log("claude.log"))
        (self.home / ".codenow" / "config").unlink()
        self.env["CODENOW_MCP_URL"] = "https://mcp-server-other.example/mcp"
        self.run_cn("cn-setup", "--skip-gateway", stdin="")
        self.assertNotIn("--client-id", self.log("claude.log").splitlines()[-1])

    def test_legacy_config_gets_repair_instructions_without_removal(self):
        config = self.home / ".claude.json"
        for extra, repair in [({}, True), ({"headers": {"X-Api-Key": "private"}}, False),
                              ({"oauth": {"clientId": "codenow-api-mcp", "callbackPort": 8080}}, False)]:
            config.write_text(json.dumps({"mcpServers": {"codenow": {"url": self.url, **extra}}}))
            out = self.run_cn("cn-doctor", "--skip-gateway")
            self.assertEqual("claude mcp remove codenow --scope user" in out.stdout, repair)
            self.assertNotIn("private", out.stdout)
            self.assertEqual(self.log("claude.log"), "")
