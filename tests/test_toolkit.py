#!/usr/bin/env python3
"""
Unit tests for ai-agentic-toolkit scripts (zero external dependencies).
Run with: python3 -m unittest discover -s tests -v
"""

import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPTS = ROOT / "scripts"

sys.path.insert(0, str(SCRIPTS))
import e2e_runner  # noqa: E402


def run_cmd(cmd: list[str], cwd: Path | None = None, env: dict[str, str] | None = None) -> subprocess.CompletedProcess[str]:
    merged_env = os.environ.copy()
    if env:
        merged_env.update(env)
    return subprocess.run(
        cmd,
        cwd=str(cwd or ROOT),
        env=merged_env,
        capture_output=True,
        text=True,
        timeout=30,
    )


class TestInstallScript(unittest.TestCase):
    def test_install_preserves_custom_files_and_check_ignores_customized_agents_md(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp) / "target-repo"
            (repo / "scripts").mkdir(parents=True)
            (repo / "scripts" / "custom.sh").write_text("#!/bin/sh\necho custom\n", encoding="utf-8")
            (repo / ".claude" / "skills" / "my-custom-skill").mkdir(parents=True)
            (repo / ".claude" / "skills" / "my-custom-skill" / "SKILL.md").write_text("custom", encoding="utf-8")

            res = run_cmd([str(SCRIPTS / "install.sh"), "--target", str(repo), "--with-claude-md"])
            self.assertEqual(res.returncode, 0, res.stderr + res.stdout)

            # Existing custom files must remain intact
            self.assertTrue((repo / "scripts" / "custom.sh").is_file())
            self.assertTrue((repo / ".claude" / "skills" / "my-custom-skill" / "SKILL.md").is_file())

            # Toolkit scripts installed directly under scripts/
            self.assertTrue((repo / "scripts" / "verify_changes.sh").is_file())
            self.assertTrue((repo / "AGENTS.md").is_file())
            self.assertEqual((repo / "CLAUDE.md").read_text(encoding="utf-8").strip(), "@AGENTS.md")

            # Customizing AGENTS.md should not trigger --check drift
            (repo / "AGENTS.md").write_text("# Custom Repo AGENTS.md\n", encoding="utf-8")
            chk = run_cmd([str(SCRIPTS / "install.sh"), "--target", str(repo), "--check"])
            self.assertEqual(chk.returncode, 0, chk.stdout + chk.stderr)

            # Modifying a toolkit script should trigger --check drift
            (repo / "scripts" / "init_task.sh").write_text("# modified\n", encoding="utf-8")
            chk_drift = run_cmd([str(SCRIPTS / "install.sh"), "--target", str(repo), "--check"])
            self.assertNotEqual(chk_drift.returncode, 0)
            self.assertIn("[DRIFT]", chk_drift.stdout)


class TestInitTaskScript(unittest.TestCase):
    def test_scaffold_and_reject_invalid_task_id(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            ws = Path(tmp)
            bad = run_cmd([str(SCRIPTS / "init_task.sh"), "../escape", "--workspace", str(ws)])
            self.assertNotEqual(bad.returncode, 0)

            ok = run_cmd([str(SCRIPTS / "init_task.sh"), "FEAT-42", "--workspace", str(ws)])
            self.assertEqual(ok.returncode, 0, ok.stderr + ok.stdout)

            task_dir = ws / ".ai-workspace" / "tasks" / "FEAT-42"
            for name in ("task.md", "plan.md", "e2e_report.md", "pr-desc.md"):
                content = (task_dir / name).read_text(encoding="utf-8")
                self.assertIn("FEAT-42", content)
                self.assertNotIn("{{TASK_ID}}", content)


class TestCollectDiagScript(unittest.TestCase):
    def test_redacts_secrets_case_insensitively(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            log_file = Path(tmp) / "app.log"
            log_file.write_text(
                "\n".join([
                    "ERROR: auth failed with Bearer eyJhbGciOiJIUzI1NiJ9.abc.def",
                    "FATAL: api_key=super_secret_token_12345 failed",
                    "ERROR: db connect postgres://admin:mySecretPass@db.local:5432/app failed",
                ]) + "\n",
                encoding="utf-8",
            )
            res = run_cmd([str(SCRIPTS / "collect_diag.sh"), str(log_file)], cwd=Path(tmp))
            self.assertEqual(res.returncode, 0, res.stderr + res.stdout)
            self.assertNotIn("eyJhbGciOiJIUzI1NiJ9", res.stdout)
            self.assertNotIn("super_secret_token_12345", res.stdout)
            self.assertNotIn("mySecretPass", res.stdout)
            self.assertIn("<REDACTED>", res.stdout)


class TestE2ERunner(unittest.TestCase):
    def test_parse_scenarios_strips_ansi(self) -> None:
        raw = "\x1b[32m[PASS]\x1b[0m Create item\n\x1b[31mFAIL:\x1b[0m Delete item\n"
        parsed = e2e_runner.parse_scenarios(raw)
        self.assertEqual(parsed, [("PASS", "Create item"), ("FAIL", "Delete item")])

    def test_e2e_runner_cli_writes_report(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            ws = Path(tmp)
            res = run_cmd(
                [
                    sys.executable,
                    str(SCRIPTS / "e2e_runner.py"),
                    "--task",
                    "T-1",
                    "--cwd",
                    str(ws),
                    "--cmd",
                    "python3 -c \"print('[PASS] healthcheck')\"",
                ],
                cwd=ws,
            )
            self.assertEqual(res.returncode, 0, res.stderr + res.stdout)
            report = ws / ".ai-workspace" / "tasks" / "T-1" / "e2e_report.md"
            self.assertTrue(report.is_file())
            text = report.read_text(encoding="utf-8")
            self.assertIn("| E2E-1 | healthcheck | **PASS** |", text)


class TestRepoMap(unittest.TestCase):
    def test_repo_map_ignores_ai_workspace(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            ws = Path(tmp)
            (ws / "main.py").write_text("print('hi')\n", encoding="utf-8")
            (ws / ".ai-workspace").mkdir()
            (ws / ".ai-workspace" / "secret.py").write_text("x = 1\n", encoding="utf-8")
            res = run_cmd([sys.executable, str(SCRIPTS / "repo_map.py"), str(ws)], cwd=ws)
            self.assertEqual(res.returncode, 0, res.stderr + res.stdout)
            self.assertIn("main.py", res.stdout)
            self.assertNotIn("secret.py", res.stdout)


class TestVerifyChanges(unittest.TestCase):
    def test_node_script_detection_no_false_positive(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            ws = Path(tmp)
            (ws / "package.json").write_text(
                '{"name": "demo", "description": "build tool", "scripts": {}}\n',
                encoding="utf-8",
            )
            res = run_cmd([str(SCRIPTS / "verify_changes.sh"), "--dir", str(ws)], cwd=ws)
            self.assertEqual(res.returncode, 0, res.stderr + res.stdout)
            self.assertIn("SKIP | BUILD", res.stdout)
            self.assertIn("SKIP | LINT", res.stdout)
            self.assertIn("SKIP | TEST", res.stdout)


class TestPrContext(unittest.TestCase):
    def test_warns_on_debug_print_and_todo(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            ws = Path(tmp)
            run_cmd(["git", "init", "-b", "main"], cwd=ws)
            run_cmd(["git", "config", "user.email", "test@example.com"], cwd=ws)
            run_cmd(["git", "config", "user.name", "Test"], cwd=ws)
            (ws / "app.js").write_text("const a = 1;\n", encoding="utf-8")
            run_cmd(["git", "add", "."], cwd=ws)
            run_cmd(["git", "commit", "-m", "init"], cwd=ws)

            run_cmd(["git", "checkout", "-b", "feature/test"], cwd=ws)
            (ws / "app.js").write_text("const a = 1;\nconsole.log(a);\n// TODO: clean up\n", encoding="utf-8")
            run_cmd(["git", "add", "."], cwd=ws)
            run_cmd(["git", "commit", "-m", "add debug"], cwd=ws)

            res = run_cmd([str(SCRIPTS / "pr_context.sh"), "main"], cwd=ws)
            self.assertEqual(res.returncode, 0, res.stderr + res.stdout)
            self.assertIn("Possible leftover debug statement", res.stdout)
            self.assertIn("TODO/FIXME/HACK marker", res.stdout)


if __name__ == "__main__":
    unittest.main()
