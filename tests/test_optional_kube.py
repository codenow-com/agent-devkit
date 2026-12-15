from tests.test_uv import FakeToolsCase, write_exe


class ClusterAccessTest(FakeToolsCase):
    def setUp(self):
        super().setUp()
        write_exe(self.bin / "curl", "exit 1\n")

    def test_no_cluster_tools_required(self):
        for command in ("cn-setup", "cn-doctor"):
            result = self.run_cn(command, "--skip-gateway", stdin="")
            self.assertIn("done. Next:" if command == "cn-setup" else "problem(s)", result.stdout)
            self.assertNotRegex(result.stdout + result.stderr, "kubectl|pinniped|kubeconfig")

    def test_saved_config_only_checked_on_request(self):
        config = self.home / ".codenow"
        config.mkdir(exist_ok=True)
        (self.home / "cluster").touch()
        (config / "config").write_text("KUBECONFIG_FILE=~/cluster\n")
        write_exe(self.bin / "kubectl", 'echo "$KUBECONFIG" >> "$FAKE_STATE/cluster.log"\n')
        write_exe(self.bin / "pinniped", "exit 0\n")
        self.run_cn("cn-doctor", "--skip-gateway")
        self.assertEqual(self.log("cluster.log"), "")
        result = self.run_cn("cn-doctor", "--skip-gateway", "--with-kube")
        self.assertIn("kubeconfig: ok", result.stdout)
        self.assertEqual(self.log("cluster.log").strip(), str(self.home / "cluster"))

    def test_explicit_report_requires_configuration(self):
        result = self.run_cn("cn-doctor", "--with-kube", "--skip-gateway")
        self.assertIn("no kubeconfig set", result.stdout)
        self.assertEqual(result.returncode, 1)
