import hashlib,json,tempfile,unittest,sys
from pathlib import Path
from unittest.mock import patch
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import produce_final

class FrozenBaselineTests(unittest.TestCase):
 def setUp(self):
  self.temp=tempfile.TemporaryDirectory();self.addCleanup(self.temp.cleanup)
  self.root=Path(self.temp.name);self.package=self.root/'episode';self.package.mkdir()
  (self.root/'engine/content_pipeline').mkdir(parents=True)
  self.source=self.root/'renderer.py';self.source.write_text('approved')
  self.digest=hashlib.sha256(self.source.read_bytes()).hexdigest()
  (self.root/'engine/content_pipeline/production_baseline.json').write_text(json.dumps({'protectedFiles':{'renderer.py':self.digest}}))
 def test_frozen_inputs_pass_without_optional_argument(self):
  with patch.object(produce_final,'ROOT',self.root):
   self.assertEqual(produce_final.protected_inputs(self.package),{'renderer.py':self.digest})
 def test_changed_engine_fails_before_render(self):
  self.source.write_text('changed')
  with patch.object(produce_final,'ROOT',self.root),self.assertRaisesRegex(SystemExit,'Frozen production input changed'):
   produce_final.protected_inputs(self.package)
 def test_override_cannot_bypass_baseline(self):
  override=self.root/'override.json';override.write_text(json.dumps({'renderer.py':'different'}))
  with patch.object(produce_final,'ROOT',self.root),self.assertRaisesRegex(SystemExit,'Conflicting protected input'):
   produce_final.protected_inputs(self.package,override)
if __name__=='__main__':unittest.main()
