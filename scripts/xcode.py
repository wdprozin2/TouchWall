"""Regenerate the Xcode project without external dependencies (Python 3.10+)."""
from pathlib import Path
import json,shutil
root=Path('ios')
proj=root/'TouchWall.xcodeproj'
proj.mkdir(exist_ok=True)
assets=root/'Assets.xcassets'
icons=assets/'AppIcon.appiconset'
icons.mkdir(parents=True,exist_ok=True)
shutil.copy(root/'TouchWallCamera/Resources/Icon.png',icons/'Icon.png')
info={'info':{'version':1,'author':'xcode'}}
(assets/'Contents.json').write_text(json.dumps(info))
(icons/'Contents.json').write_text(json.dumps(dict(info,images=[dict(filename='Icon.png',idiom='universal',platform='ios',size='1024x1024')])))
objects=[]
def key(i):return f'A{i:023X}'
def add(i,kind,body):
 objects.append(key(i)+' = {isa = '+kind+'; '+body+' };')
 return key(i)
def items(keys):return '('+','.join(keys)+')'
refs=[];build=[]
for i,path in enumerate(sorted((root/'TouchWallCamera/Sources').rglob('*.swift'))+[assets]):
 typ='folder.assetcatalog' if path==assets else 'sourcecode.swift'
 refs.append(add(100+i,'PBXFileReference',f'lastKnownFileType = {typ}; path = "{path.relative_to(root).as_posix()}"; sourceTree = "<group>";'))
 build.append(add(200+i,'PBXBuildFile',f'fileRef = {refs[-1]};'))
product=add(2,'PBXFileReference','explicitFileType = wrapper.application; path = TouchWallCamera.app; sourceTree = BUILT_PRODUCTS_DIR;')
products=add(3,'PBXGroup',f'children = ({product}); name = Products; sourceTree = "<group>";')
group=add(4,'PBXGroup',f'children = {items(refs+[products])}; sourceTree = "<group>";')
src=add(5,'PBXSourcesBuildPhase',f'buildActionMask = 2147483647; files = {items(build[:-1])}; runOnlyForDeploymentPostprocessing = 0;')
res=add(6,'PBXResourcesBuildPhase',f'buildActionMask = 2147483647; files = ({build[-1]}); runOnlyForDeploymentPostprocessing = 0;')
for i in (10,20):
 configs=[]
 for n,name in enumerate(['Debug','Release']):
  options='SDKROOT = iphoneos; IPHONEOS_DEPLOYMENT_TARGET = 16.0; SWIFT_VERSION = 5.0; CLANG_ENABLE_MODULES = YES;'
  if i==20:options+=' PRODUCT_BUNDLE_IDENTIFIER = br.touchwall.camera; PRODUCT_NAME = TouchWallCamera; CODE_SIGN_STYLE = Automatic; TARGETED_DEVICE_FAMILY = 1; INFOPLIST_FILE = TouchWallCamera/Info.plist; GENERATE_INFOPLIST_FILE = YES; ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon; CURRENT_PROJECT_VERSION = 1; MARKETING_VERSION = 0.1.0;'
  if n==0:options+=' SWIFT_OPTIMIZATION_LEVEL = "-Onone";'
  configs.append(add(i+n,'XCBuildConfiguration',f'buildSettings = {{ {options} }}; name = {name};'))
 add(i+2,'XCConfigurationList',f'buildConfigurations = {items(configs)}; defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;')
target=add(7,'PBXNativeTarget',f'buildConfigurationList = {key(22)}; buildPhases = ({src},{res}); buildRules = (); dependencies = (); name = TouchWallCamera; productName = TouchWallCamera; productReference = {product}; productType = "com.apple.product-type.application";')
add(1,'PBXProject',f'buildConfigurationList = {key(12)}; compatibilityVersion = "Xcode 14.0"; developmentRegion = en; knownRegions = (en,Base); mainGroup = {group}; productRefGroup = {products}; projectDirPath = ""; projectRoot = ""; targets = ({target});')
(proj/'project.pbxproj').write_text('// !$*UTF8*$!\n{ archiveVersion = 1; classes = {}; objectVersion = 56; objects = {\n'+'\n'.join(objects)+'\n}; rootObject = '+key(1)+'; }\n')
