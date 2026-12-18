# PureRep · B 双片负形 P

2026-12-17 产品负责人选定[探索板](exploration-board.png)中间稿。纸白左片和淡抹茶绿右片围出 P，呼应 PureRep 首字母。字标沿用 PureRep 大小写，字体样式供后续排版参考。

![三款图形的明暗、单色和圆形对照](preview.png)

[原尺寸预览](preview.html) · [对比源稿](preview.svg) · [彩色](purerep-brand.svg) · [单色](purerep-brand-mono.svg) · [横排组合](purerep-wordmark.svg)

- 彩色版保留深绿底 #466B40、纸白 #FAFAF8 和抹茶绿 #A8C3A0。单色版以白色合并两片，保留 P 内孔和下方开口。
- 每列依次为 64 px、48 px 圆形和 24 px。A 壶铃的斜线缩小后不明显，C 完成勾容易联想到待办。B 在 24 px 下片间开口约 1.4 px，避免再加粗或收窄。图标内不放字。深色背景下若底板边界不明显，优先保证图形可读。
- 以 100 × 100 画布等比缩放，保留留白。圆形只用于模拟裁切，平台图标导出时另行验证遮罩和真机显示。
- 探索板由内置图像生成工具按文字描述生成，未用外部参考图。项目内重绘 SVG 路径，PNG 对比图由 Chrome 渲染。字标调用 Arial、Microsoft YaHei 或系统无衬线字体，无内嵌字体，跨设备字宽可能不同。公开前复核生成素材使用条款、实际字体分发许可、名称与商标。

## 02-01 移动端资源

[Flutter 首屏图形](purerep-brand.png)从彩色 SVG 按 352 × 352 导出，显示为 88 个逻辑像素。已安装 Playwright 和 Chrome 的开发环境可在仓库根目录运行 `node tools/export-icons.cjs`，离线重新生成 Flutter、Android 常规密度、iOS 桌面和启动图标。应用构建直接使用已导出文件。Playwright 为 Microsoft 维护的 Apache 2.0 开发工具，Chrome 仅作本机渲染。

Android 8.0 起使用[自适应图标](../../android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml)，[前景](../../android/app/src/main/res/drawable/launcher_mark.xml)与 SVG 共用双片轮廓，围绕中心缩小到 72% 以留出系统遮罩空间。调整源路径时须同步矢量前景。iOS 桌面图标导出为不透明的方形底板，圆角交给系统。真机裁切和图标外观留待对应设备复验。
