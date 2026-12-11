"""conf: settings come from the environment, then the installer's env file."""
import os, tempfile, unittest
from unittest import mock

from lk import conf


class EnvFile(unittest.TestCase):
    def test_reads_quoted_and_plain_values_and_skips_the_rest(self):
        with tempfile.NamedTemporaryFile("w", delete=False) as f:
            f.write('LLAMA_DIR="/opt/llama/vulkan"\nLLAMA_DEVICE=Vulkan1\nexport LLAMA_DIR LLAMA_DEVICE\n# note\n')
        try:
            self.assertEqual(conf.env_file(f.name), {"LLAMA_DIR": "/opt/llama/vulkan", "LLAMA_DEVICE": "Vulkan1"})
        finally:
            os.unlink(f.name)
        self.assertEqual(conf.env_file("/nonexistent/env"), {})

    def test_environment_wins_over_the_file_then_the_default(self):
        with mock.patch.dict(conf._ENV, {"LOOKUP_BOOKS": "/from/file"}, clear=True):
            with mock.patch.dict(os.environ, {"LOOKUP_BOOKS": "/from/env"}):
                self.assertEqual(conf.setting("LOOKUP_BOOKS", "/default"), "/from/env")
            with mock.patch.dict(os.environ, {}, clear=True):
                self.assertEqual(conf.setting("LOOKUP_BOOKS", "/default"), "/from/file")
                self.assertEqual(conf.setting("MISSING", "/default"), "/default")


if __name__ == "__main__":
    unittest.main()
