"""Exercise cleanup only in isolated copies of the skill."""

from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


class ClearAgentTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name).resolve() / 'test workspace'
        self.script = self.root / 'Skills/review-game/scripts/clear_agent.py'
        self.script.parent.mkdir(parents=True)
        shutil.copyfile(Path(__file__).resolve().parents[1] / 'scripts/clear_agent.py', self.script)
        self.agent = self.root / 'Tools/Agent'
        self.agent.mkdir(parents=True)

    def clear(self):
        return subprocess.run([sys.executable, '-B', str(self.script)], cwd=self.root,
                              capture_output=True, text=True)

    def test_clears_all_tasks_and_hidden_entries_without_following_links(self):
        evidence = self.root / 'project/review/report.md'
        evidence.parent.mkdir(parents=True)
        evidence.write_text('keep')
        (self.agent / 'review-game/preview-test/web').mkdir(parents=True)
        (self.agent / 'review-game/link').symlink_to(evidence.parent)
        (self.agent / 'link').symlink_to(evidence.parent)
        (self.agent / '.hidden').mkdir()
        (self.agent / '.hidden/log').touch()
        (self.agent / 'other-task.txt').touch()
        for _ in range(2):
            result = self.clear()
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(list(self.agent.iterdir()), [])
            self.assertEqual(evidence.read_text(), 'keep')

    def test_rejects_redirected_agent_or_tools(self):
        for directory in (self.agent, self.agent.parent):
            with self.subTest(directory=directory):
                target = self.root / f'redirected-{directory.name}'
                directory.rename(target)
                directory.symlink_to(target)
                marker = self.agent / 'keep'
                marker.touch()
                self.assertNotEqual(self.clear().returncode, 0)
                self.assertTrue(marker.exists())
                directory.unlink()
                target.rename(directory)

    def test_waits_for_running_preview(self):
        web = self.agent / 'review-game/preview-test/web'
        web.mkdir(parents=True)
        command = [sys.executable, '-u', '-m', 'http.server', '0', '--bind', '127.0.0.1',
                   '--directory', str(web)]
        with subprocess.Popen(command, stdout=subprocess.PIPE, text=True) as server:
            try:
                self.assertIn('Serving HTTP', server.stdout.readline())
                result = self.clear()
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(str(server.pid), result.stderr)
                self.assertTrue(web.exists())
                self.assertIsNone(server.poll())
            finally:
                server.terminate()
        self.assertEqual(self.clear().returncode, 0)
        self.assertEqual(list(self.agent.iterdir()), [])


if __name__ == '__main__':
    unittest.main()
