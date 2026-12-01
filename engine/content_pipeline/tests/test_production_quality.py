import sys,unittest,tempfile,hashlib
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from production_quality_gate import layout_errors,state_errors,route_label_errors
from validate_series import approval_errors
class ProductionGateRegression(unittest.TestCase):
 def layer(self,**changes):
  l={'id':'server','sceneIndex':0,'startEvent':'spoken','hideEvent':None,'delayMs':0,'role':'illustration','bounds':[100,400,300,400],'texts':[]};l.update(changes);return l
 def manifest(self,layer):return {'fontLoaded':True,'layers':[layer],'routes':[],'regions':{'illustration':[60,360,960,1160]}}
 def test_complete_component_bounds(self):
  self.assertTrue(layout_errors(self.manifest(self.layer(bounds=[950,400,300,400]))))
 def test_text_container_overflow(self):
  self.assertTrue(layout_errors(self.manifest(self.layer(texts=[{'text':'teaser','fontSize':40,'box':[100,400,200,100],'bounds':[100,400,230,80]}]))))
 def test_development_label(self):
  self.assertTrue(layout_errors(self.manifest(self.layer(texts=[{'text':'EPISODE 01 / KEYFRAME','fontSize':32,'box':[100,400,300,100],'bounds':[100,400,300,80]}]))))
 def test_early_reveal(self):
  self.assertTrue(state_errors(self.manifest(self.layer()),[{'time':0,'layers':['server']}],[{'targetId':'spoken','startSeconds':1}]))
 def test_missing_event_execution(self):
  self.assertTrue(state_errors(self.manifest(self.layer()),[{'time':2,'layers':['server']}],[{'targetId':'spoken','startSeconds':1},{'targetId':'unhandled','startSeconds':2}]))
 def test_connector_label_collision(self):
  l=self.layer(texts=[{'text':'Order app','fontSize':34,'box':[100,400,200,60],'bounds':[100,400,200,60]}]);m=self.manifest(l)
  m['routes']=[{'sceneIndex':0,'targetId':'spoken','start':{'x':80,'y':430},'control':{'x':180,'y':430},'end':{'x':330,'y':430}}]
  self.assertTrue(route_label_errors(m))
 def test_missing_font_fails(self):
  m=self.manifest(self.layer());m['fontLoaded']=False;self.assertTrue(layout_errors(m))
 def test_valid_complete_layer(self):
  m=self.manifest(self.layer());self.assertEqual(layout_errors(m),[]);self.assertEqual(state_errors(m,[{'time':0,'layers':[]},{'time':1.1,'layers':['server']}],[{'targetId':'spoken','startSeconds':1}]),[])
 def test_approved_package_accepted_and_changed_script_rejected(self):
  with tempfile.TemporaryDirectory() as tmp:
   p=Path(tmp);hashes={}
   for name in ['video_content.json','storyboard.json']:
    (p/name).write_text('{}');hashes[name]=hashlib.sha256(b'{}').hexdigest()
   manifest={'lifecycleStatus':'Ready to Publish','approval':{'status':'approved','approvedFileHashes':hashes}}
   self.assertEqual(approval_errors(p,manifest),[])
   (p/'video_content.json').write_text('{"changed":true}')
   self.assertTrue(approval_errors(p,manifest))
 def test_production_requires_approval(self):
  self.assertTrue(approval_errors(Path('.'),{'lifecycleStatus':'In Production','approval':{'status':'pending'}}))
 def test_draft_can_remain_pending(self):
  self.assertEqual(approval_errors(Path('.'),{'lifecycleStatus':'Script Ready','approval':{'status':'pending'}}),[])
if __name__=='__main__':unittest.main()
