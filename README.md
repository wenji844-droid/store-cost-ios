# 商品成本助手（iPhone）

原生 SwiftUI iOS 工程，连接 `http://103.236.96.203:666` 商品 API。

客户端首次登录后保存登录令牌；服务器按最近一次成功请求滑动续期，连续 30 天没有访问才要求重新输入账号密码。客户端不提供注册或密码找回入口，账号由后台管理员创建。

## 功能

- 后置摄像头实时识别 EAN-13 / EAN-8 / UPC / Code 128 条码。
- 扫描已有条码时直接加入组合清单；未收录条码会带入商品录入表单。
- 录入商品名称、条码、成本和商品图片，写入云端。
- 商品搜索显示缩略图，点开查看大图、条码和成本。
- 组合选择数量、移除商品、实时计算合计成本。

## 用 Xcode 构建

1. 在 macOS 上用 Xcode 打开 `StoreCost.xcodeproj`。
2. 在 Signing & Capabilities 选择自己的 Apple 开发团队，并修改 Bundle Identifier（默认 `com.storecost.helper.ios`）。
3. 连接 iPhone 或选择模拟器，运行；安装到真机时首次扫码会询问相机权限。
4. 导出 IPA：Product → Archive → Distribute App。

最低系统 iOS 16。工程已配置相机用途说明和 HTTP 接口传输配置。
