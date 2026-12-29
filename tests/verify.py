"""Independent checks for markers, perspective, packages and protocol."""
import json, re, unittest, zipfile, plistlib
from pathlib import Path
import cv2 as cv
import numpy as np
import jsonschema

class Project(unittest.TestCase):
 def test_markers(self):
  codes=[]
  for file in ['android/calibration/Board.kt','ios/TouchWallCamera/Sources/Geometry/Projective.swift']:
   src=Path(file).read_text(encoding='utf8')
   codes.append([int(x,16) for x in re.findall(r'0x[0-9a-f]{4}\b',src)])
  self.assertEqual(codes[0],codes[1])
  self.assertEqual(len(codes[0]),5)
  dictionary=cv.aruco.getPredefinedDictionary(cv.aruco.DICT_4X4_50)
  image=np.full((1000,1600),255,np.uint8)
  centers=[]
  for i,(x,y) in enumerate([(45,45),(1375,45),(1375,775),(45,775),(710,410)]):
   bits=np.array(list(map(int,f'{codes[0][i]:016b}')),np.uint8).reshape(4,4)
   tile=np.repeat(np.repeat(np.pad(bits,1)*255,30,axis=0),30,axis=1)
   self.assertTrue(np.array_equal(tile,cv.aruco.generateImageMarker(dictionary,i,180)))
   image[y:y+180,x:x+180]=tile
   centers.extend([(x,y),(x+179,y),(x+179,y+179),(x,y+179)])
  src=np.float32([[0,0],[1599,0],[1599,999],[0,999]])
  dest=np.float32([[290,120],[1500,50],[1420,900],[75,700]])
  observed=cv.warpPerspective(image,cv.getPerspectiveTransform(src,dest),(1600,1000))
  corners,ids,_=cv.aruco.ArucoDetector(dictionary).detectMarkers(observed)
  self.assertEqual(sorted(ids.ravel()),list(range(5)))
  ref=np.float32(centers).reshape(5,4,2)[ids.ravel()].reshape(-1,2)
  h,_=cv.findHomography(np.vstack(corners).reshape(-1,2),ref,cv.RANSAC,3)
  predicted=cv.perspectiveTransform(dest[None],h)[0]
  self.assertLess(np.linalg.norm(predicted-src,axis=1).max(),4)
 def test_schema(self):
  check=json.loads(Path('shared/schemas/event.json').read_text())
  event=json.loads(Path('shared/fixtures/down.json').read_text())
  jsonschema.validate(event,check)
  event['contacts'][0]['x']=1.1
  with self.assertRaises(jsonschema.ValidationError):jsonschema.validate(event,check)
 def test_ipa(self):
  with zipfile.ZipFile('releases/TouchWall.ipa') as z:
   self.assertIsNone(z.testzip())
   base='Payload/TouchWallCamera.app/'
   info=plistlib.loads(z.read(base+'Info.plist'))
   self.assertEqual(info['MinimumOSVersion'],'16.0')
   for k in ['NSCameraUsageDescription','NSLocalNetworkUsageDescription','NSBonjourServices']:self.assertIn(k,info)
   self.assertEqual(z.read(base+info['CFBundleExecutable'])[:4],bytes.fromhex('cffaedfe'))
 def test_apk(self):
  with zipfile.ZipFile('releases/TouchWall-debug.apk') as z:
   self.assertIsNone(z.testzip())
   self.assertIn('classes.dex',z.namelist())
   self.assertFalse(any(n.endswith('.so') for n in z.namelist()))
 def test_xcode(self):
  import openstep_parser as op
  with open('ios/TouchWall.xcodeproj/project.pbxproj') as f:proj=op.OpenStepDecoder.ParseFromFile(f)
  objects=proj['objects']
  self.assertEqual(objects[proj['rootObject']]['isa'],'PBXProject')
  for src in Path('ios/TouchWallCamera/Sources').rglob('*.swift'):
   self.assertTrue(any(x.get('path')==src.relative_to('ios').as_posix() for x in objects.values()))
if __name__=='__main__':unittest.main(verbosity=2)
