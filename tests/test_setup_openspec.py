from tests.test_uv import FakeToolsCase, write_exe


class OpenSpecProbeTest(FakeToolsCase):
    def test_broken_openspec_does_not_stop_checks_after_docker(self):
        write_exe(self.bin / "docker", "exit 0\n")
        write_exe(self.bin / "curl", "exit 1\n")
        write_exe(self.bin / "openspec", 'echo "node: not found" >&2\nexit 127\n')
        for command, summary in (("cn-setup", "done. Next:"), ("cn-doctor", "problem(s)")):
            with self.subTest(command=command):
                result = self.run_cn(command, "--skip-gateway", stdin="")
                self.assertIn("Docker with Compose: ok", result.stdout)
                self.assertIn("openspec --version failed", result.stdout)
                self.assertIn("found uv", result.stdout)
                self.assertIn(summary, result.stdout)
