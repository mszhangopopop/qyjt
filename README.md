# 区域截图

截图工具：冻结标记、长截图滚动拼接、OCR、百度与 AI 翻译/问答、Sileo 页面翻译、URL 深链触发。

仅测试iOS16/17.0

由于原版不是完全兼容iOS17，会一两个功能会在iOS17不正常使用，自行ai修复

## 编译

需要 Theos

    make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless

roothide 需要 roothide 版 Theos：

    make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=roothide


