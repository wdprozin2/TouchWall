from pathlib import Path
from zipfile import ZipFile,ZIP_DEFLATED
import hashlib
base=Path(__file__).resolve().parent.parent
artifacts=base/'releases'
files=[artifacts/n for n in ['TouchWall-debug.apk','TouchWall.ipa']]
(artifacts/'SHA256SUMS.txt').write_text(''.join(hashlib.sha256(p.read_bytes()).hexdigest()+'  '+p.name+'\n' for p in files))
with ZipFile(base/'TouchWall.zip','w',ZIP_DEFLATED) as z:
 for p in sorted(base.rglob('*')):
  if not p.is_file():continue
  rel=p.relative_to(base)
  if set(rel.parts)&{'.git','.gradle','.kotlin','build','.build','.bsp','xtool','__pycache__','xcuserdata'}:continue
  if p.name in {'local.properties','.checks'} or p.suffix in {'.log','.zip','.jks','.keystore','.p12','.pem','.mobileprovision'}:continue
  if rel.parts[0] not in {'android','ios','shared','scripts','tests','releases','docs'} and p.name not in {'README.md','PROGRESS.md','CHANGELOG.md','build.sh','build.bat','.gitignore'}:continue
  z.write(p,'TouchWall/'+rel.as_posix())
with ZipFile(base/'TouchWall.zip') as z:
 assert z.testzip() is None
 print(len(z.namelist()),'files')

