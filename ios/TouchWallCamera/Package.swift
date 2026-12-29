// swift-tools-version: 5.9
import PackageDescription
let package = Package(name:"TouchWallCamera", platforms:[.iOS(.v16)],
 products:[.library(name:"TouchWallCamera",targets:["TouchWallCamera"])],
 targets:[.target(name:"TouchWallCamera",path:"Sources")])
