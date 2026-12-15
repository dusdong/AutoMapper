import subprocess
import os
import sys
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path
from tempfile import TemporaryDirectory


class EnginePreparation(unittest.TestCase):
    def test_version_before_export(self):
        with TemporaryDirectory() as directory:
            out = Path(directory) / 'source'
            command = [sys.executable, '-B', Path(__file__).with_name('prepare.py'), out]
            for version in ('14.0.1', '16.2.0', '16.2.0-unified.20260229.1',
                            '16.2.0-unified.20261215.01', '16.2.0-unified.20261215.2+build'):
                with self.subTest(version=version):
                    result = subprocess.run([*command, version], capture_output=True)
                    self.assertEqual(result.returncode, 2, result.stderr)
                    self.assertFalse(out.exists())
            valid = '16.2.0-unified.20261215.2'
            # 固定的补丁摘要不能随仓库对象量或本机 Git 缩写偏好变化。
            env = dict(os.environ, GIT_CONFIG_COUNT='1', GIT_CONFIG_KEY_0='core.abbrev', GIT_CONFIG_VALUE_0='12')
            subprocess.run([*command, valid], check=True, env=env)
            project = ET.parse(out / 'src/AutoMapper/AutoMapper.csproj')
            self.assertEqual(project.findtext('PropertyGroup/Version'), valid)


if __name__ == '__main__':
    unittest.main()
